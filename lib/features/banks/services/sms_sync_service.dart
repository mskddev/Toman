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

class SmsSyncService {
  final AppDatabase _db;
  final List<BankParser> _parsers = [BluParser(), SaderatParser()];

  SmsSyncService(this._db);

  Future<SyncResult> syncMessages({int limit = 500}) async {
    final permission = await Permission.sms.request();
    if (!permission.isGranted) return SyncResult(SyncResultType.permissionDenied, 'دسترسی به پیامک‌ها داده نشد');

    // Get active bank connections
    final connections = await _db.select(_db.bankConnections).get();
    if (connections.isEmpty) return SyncResult(SyncResultType.noConnections, 'هیچ حساب بانکی متصلی یافت نشد');

    // Pre-fetch only processed SMS IDs from the database to avoid memory overhead of full entity rows
    final processedQuery = _db.selectOnly(_db.smsMessages)..addColumns([_db.smsMessages.smsId]);
    final processedRows = await processedQuery.get();
    final processedSmsIds = processedRows
        .map((row) => row.read(_db.smsMessages.smsId))
        .whereType<String>()
        .toSet();

    final query = SmsQuery();
    final messages = await query.querySms(
      kinds: [SmsQueryKind.inbox],
      count: limit, // Configurable limit
    );

    int newTransactions = 0;
    
    final List<TransactionsCompanion> newTransactionsList = [];
    final List<SmsMessagesCompanion> newSmsList = [];

    for (final message in messages) {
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
    
    // Batch insert everything outside the loop in a single DB batch to prevent UI stutter
    if (newTransactionsList.isNotEmpty || newSmsList.isNotEmpty) {
      await _db.batch((batch) {
        if (newTransactionsList.isNotEmpty) {
          batch.insertAll(_db.transactions, newTransactionsList);
        }
        if (newSmsList.isNotEmpty) {
          batch.insertAll(_db.smsMessages, newSmsList);
        }
      });
    }

    if (newTransactions == 0) {
      return SyncResult(SyncResultType.noNewTransactions, 'همگام‌سازی انجام شد');
    } else {
      return SyncResult(SyncResultType.success, 'همگام‌سازی انجام شد\n$newTransactions تراکنش جدید اضافه شد', newTransactionsCount: newTransactions);
    }
  }
}
