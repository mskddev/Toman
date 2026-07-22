import 'dart:math';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:drift/drift.dart';
import '../../../database/app_database.dart';
import '../parsers/bank_parser.dart';
import '../parsers/blu_parser.dart';
import '../parsers/saderat_parser.dart';

enum SyncResultType { success, noNewTransactions, permissionDenied, noConnections, error }

class SyncResult {
  final SyncResultType type;
  final String message;
  final int newTransactionsCount;

  SyncResult(this.type, this.message, {this.newTransactionsCount = 0});

  bool get isSuccess => type == SyncResultType.success || type == SyncResultType.noNewTransactions;
}

class SyncProgress {
  final int processedCount;
  final int newTransactionsCount;
  final String statusMessage;
  final bool isCompleted;
  final SyncResult? result;

  SyncProgress({
    required this.processedCount,
    required this.newTransactionsCount,
    required this.statusMessage,
    this.isCompleted = false,
    this.result,
  });
}

class SmsSyncService {
  final AppDatabase _db;
  final List<BankParser> _parsers = [BluParser(), SaderatParser()];
  final SmsQuery? _smsQuery;

  SmsSyncService(this._db, {SmsQuery? smsQuery}) : _smsQuery = smsQuery;

  Future<SyncResult> syncMessages({
    int limit = 500,
    void Function(SyncProgress)? onProgress,
  }) async {
    final permission = await Permission.sms.request();
    if (!permission.isGranted) {
      final res = SyncResult(SyncResultType.permissionDenied, 'دسترسی به پیامک‌ها داده نشد');
      onProgress?.call(SyncProgress(
        processedCount: 0,
        newTransactionsCount: 0,
        statusMessage: res.message,
        isCompleted: true,
        result: res,
      ));
      return res;
    }

    // Get active bank connections
    final connections = await _db.select(_db.bankConnections).get();
    if (connections.isEmpty) {
      final res = SyncResult(SyncResultType.noConnections, 'هیچ حساب بانکی متصلی یافت نشد');
      onProgress?.call(SyncProgress(
        processedCount: 0,
        newTransactionsCount: 0,
        statusMessage: res.message,
        isCompleted: true,
        result: res,
      ));
      return res;
    }

    // 1. Calculate cutoff timestamp for incremental syncing
    // Cutoff is the MINIMUM lastSyncedAt across active connections.
    // If ANY active connection has never been synced (lastSyncedAt == null), no cutoff is used so all bank messages can be parsed.
    DateTime? cutoffTimestamp;
    bool hasUnsyncedConnection = false;

    for (final conn in connections) {
      if (conn.lastSyncedAt == null) {
        hasUnsyncedConnection = true;
        break;
      }
      if (cutoffTimestamp == null || conn.lastSyncedAt!.isBefore(cutoffTimestamp)) {
        cutoffTimestamp = conn.lastSyncedAt;
      }
    }

    if (hasUnsyncedConnection) {
      cutoffTimestamp = null;
    } else if (cutoffTimestamp != null) {
      // Subtract 1-minute safety buffer for edge-case SMS delivery delays
      cutoffTimestamp = cutoffTimestamp.subtract(const Duration(minutes: 1));
    }

    // Pre-fetch only processed SMS IDs from the database to avoid memory overhead of full entity rows
    final processedQuery = _db.selectOnly(_db.smsMessages)..addColumns([_db.smsMessages.smsId]);
    final processedRows = await processedQuery.get();
    final processedSmsIds = processedRows
        .map((row) => row.read(_db.smsMessages.smsId))
        .whereType<String>()
        .toSet();

    const int chunkSize = 50;
    int currentStart = 0;
    int processedTotal = 0;
    int newTransactions = 0;
    bool hitCutoff = false;

    final List<TransactionsCompanion> newTransactionsList = [];
    final List<SmsMessagesCompanion> newSmsList = [];

    final query = _smsQuery ?? SmsQuery();

    // 2. Chunked fetching & processing loop
    while (processedTotal < limit && !hitCutoff) {
      final fetchCount = min(chunkSize, limit - processedTotal);
      
      final messages = await query.querySms(
        kinds: [SmsQueryKind.inbox],
        start: currentStart,
        count: fetchCount,
      );

      if (messages.isEmpty) break;

      for (final message in messages) {
        final msgDate = message.date;

        // Incremental cut-off check: stop processing if SMS messages are older than cutoff
        if (cutoffTimestamp != null && msgDate != null && msgDate.isBefore(cutoffTimestamp)) {
          hitCutoff = true;
          break;
        }

        // Fast check: Does any parser claim this message for an active connection?
        BankConnection? matchingConnection;
        BankParser? matchingParser;
        
        for (final connection in connections) {
          for (final parser in _parsers) {
            if (parser.bankType == connection.bankType &&
                parser.canParse(message.sender ?? '', message.body ?? '')) {
              matchingConnection = connection;
              matchingParser = parser;
              break;
            }
          }
          if (matchingParser != null) break;
        }

        if (matchingParser == null) {
          continue; // Not a relevant bank message, skip entirely
        }

        final msgIdStr = message.id?.toString();
        
        // Check in-memory processed IDs set first (extremely fast, O(1))
        if (msgIdStr != null && processedSmsIds.contains(msgIdStr)) {
          continue;
        }

        final parsed = matchingParser.parse(message.body ?? '');
        if (parsed != null && matchingConnection != null) {
          newTransactionsList.add(TransactionsCompanion.insert(
            accountId: 1, // Default account for now
            bankConnectionId: Value(matchingConnection.id),
            amount: parsed.amount,
            balanceAfter: Value(parsed.balanceAfter),
            type: parsed.type.name,
            title: Value(message.sender),
            description: Value(message.body),
            smsId: Value(message.id.toString()),
            createdAt: Value(message.date ?? DateTime.now()),
          ));
          
          newSmsList.add(SmsMessagesCompanion.insert(
            smsId: message.id.toString(),
            sender: message.sender ?? '',
            body: message.body ?? '',
            receivedAt: message.date ?? DateTime.now(),
            processed: const Value(true),
            bankConnectionId: Value(matchingConnection.id),
          ));
          
          if (msgIdStr != null) {
            processedSmsIds.add(msgIdStr); // Update in-memory cache
          }
          newTransactions++;
        }
      }

      currentStart += messages.length;
      processedTotal += messages.length;

      onProgress?.call(SyncProgress(
        processedCount: processedTotal,
        newTransactionsCount: newTransactions,
        statusMessage: 'در حال بررسی پیامک‌ها ($processedTotal)...',
      ));

      // Yield back to the Flutter event loop between batches to prevent UI stutter
      await Future<void>.delayed(const Duration(milliseconds: 1));

      if (messages.length < fetchCount) break; // Reached end of device inbox
    }
    
    // 3. Batch insert everything outside the loop in a single DB batch
    final now = DateTime.now();
    await _db.batch((batch) {
      if (newTransactionsList.isNotEmpty) {
        batch.insertAll(_db.transactions, newTransactionsList);
      }
      if (newSmsList.isNotEmpty) {
        batch.insertAll(_db.smsMessages, newSmsList);
      }
      for (final conn in connections) {
        batch.update(
          _db.bankConnections,
          BankConnectionsCompanion(lastSyncedAt: Value(now)),
          where: (t) => t.id.equals(conn.id),
        );
      }
    });

    final SyncResult finalResult = newTransactions == 0
        ? SyncResult(SyncResultType.noNewTransactions, 'همگام‌سازی انجام شد')
        : SyncResult(
            SyncResultType.success,
            'همگام‌سازی انجام شد\n$newTransactions تراکنش جدید اضافه شد',
            newTransactionsCount: newTransactions,
          );

    onProgress?.call(SyncProgress(
      processedCount: processedTotal,
      newTransactionsCount: newTransactions,
      statusMessage: finalResult.message,
      isCompleted: true,
      result: finalResult,
    ));

    return finalResult;
  }
}
