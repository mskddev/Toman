import 'package:flutter/foundation.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:drift/drift.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../parsers/bank_parser.dart';
import '../parsers/blu_parser.dart';
import '../parsers/saderat_parser.dart';

enum SyncResultType { success, noNewTransactions, permissionDenied, noConnections, error }

class SyncResult {
  final SyncResultType type;
  final String message;
  final int newTransactionsCount;

  SyncResult(this.type, this.message, {this.newTransactionsCount = 0});
}

class SmsSyncService {
  final AppDatabase _db;
  final TransactionRepository _transactionRepository;
  final List<BankParser> _parsers = [BluParser(), SaderatParser()];

  SmsSyncService(this._db) : _transactionRepository = TransactionRepository(_db);

  Future<SyncResult> syncMessages({int limit = 500}) async {
    final permission = await Permission.sms.request();
    if (!permission.isGranted) return SyncResult(SyncResultType.permissionDenied, 'دسترسی به پیامک‌ها داده نشد');

    // Get active bank connections
    final connections = await _db.select(_db.bankConnections).get();
    if (connections.isEmpty) return SyncResult(SyncResultType.noConnections, 'هیچ حساب بانکی متصلی یافت نشد');

    // Pre-fetch all processed SMS IDs from the database once to avoid N queries inside the loop
    final processedMsgs = await _db.select(_db.smsMessages).get();
    final processedSmsIds = processedMsgs.map((e) => e.smsId).toSet();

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
      if (parsed != null) {
        newTransactionsList.add(TransactionsCompanion.insert(
          accountId: 1, // Default account for now
          bankConnectionId: Value(matchingConnection!.id),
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
          bankConnectionId: Value(matchingConnection!.id),
        ));
        
        if (msgIdStr != null) {
          processedSmsIds.add(msgIdStr); // Update in-memory cache
        }
        newTransactions++;
      }
    }
    
    // Batch insert everything outside the loop to prevent dropping frames
    if (newTransactionsList.isNotEmpty || newSmsList.isNotEmpty) {
      await _db.transaction(() async {
        for (var t in newTransactionsList) {
          await _transactionRepository.insertTransaction(t);
        }
        for (var s in newSmsList) {
          await _db.into(_db.smsMessages).insert(s);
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
