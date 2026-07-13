import 'package:flutter/foundation.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:drift/drift.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../parsers/bank_parser.dart';
import '../parsers/blu_parser.dart';
import '../parsers/saderat_parser.dart';

class SmsSyncService {
  final AppDatabase _db;
  final TransactionRepository _transactionRepository;
  final List<BankParser> _parsers = [BluParser(), SaderatParser()];

  SmsSyncService(this._db) : _transactionRepository = TransactionRepository(_db);

  Future<String> syncMessages() async {
    final permission = await Permission.sms.request();
    if (!permission.isGranted) return 'دسترسی به پیامک‌ها داده نشد';

    // Get active bank connections
    final connections = await _db.select(_db.bankConnections).get();
    if (connections.isEmpty) return 'هیچ حساب بانکی متصلی یافت نشد';

    // Pre-fetch all processed SMS IDs from the database once to avoid N queries inside the loop
    final processedMsgs = await _db.select(_db.smsMessages).get();
    final processedSmsIds = processedMsgs.map((e) => e.smsId).toSet();

    final query = SmsQuery();
    final messages = await query.querySms(
      kinds: [SmsQueryKind.inbox],
      count: 1000, // Query last 1000 messages (configurable in future settings)
    );

    int newTransactions = 0;
    int skippedMessages = 0;
    int processedMessages = 0;

    for (final message in messages) {
      // Fast check: Does any parser claim this message for an active connection?
      // This protects privacy (we don't query DB for personal SMS) and optimizes speed.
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
        skippedMessages++;
        continue; // Not a relevant bank message, skip entirely
      }

      final msgIdStr = message.id?.toString();
      
      // 1. Check in-memory processed IDs set first (extremely fast, avoids DB queries for 99.9% of messages)
      if (msgIdStr != null && processedSmsIds.contains(msgIdStr)) {
        skippedMessages++;
        continue;
      }

      // 2. Fallback: If not found in processedSmsIds, do a database check for safety
      var alreadyProcessed = await (_db.select(_db.smsMessages)
            ..where((t) => t.smsId.equals(message.id.toString())))
          .get();
          
      if (alreadyProcessed.isEmpty && message.body != null) {
        // Check if we already have a message from the same sender with the exact same body and date (within 2 seconds)
        final msgDate = message.date ?? DateTime.now();
        final startRange = msgDate.subtract(const Duration(seconds: 2));
        final endRange = msgDate.add(const Duration(seconds: 2));
        
        alreadyProcessed = await (_db.select(_db.smsMessages)
              ..where((t) => 
                t.sender.equals(message.sender ?? '') & 
                t.body.equals(message.body!) &
                t.receivedAt.isBiggerOrEqualValue(startRange) &
                t.receivedAt.isSmallerOrEqualValue(endRange)
              ))
            .get();
      }

      if (alreadyProcessed.isNotEmpty) {
        if (msgIdStr != null) {
          processedSmsIds.add(msgIdStr); // Sync in-memory cache
        }
        skippedMessages++;
        continue;
      }

      processedMessages++;
      debugPrint('Parsing SMS from ${message.sender}: ${message.body}');
      final parsed = matchingParser.parse(message.body ?? '');
      if (parsed != null) {
        await _transactionRepository.insertTransaction(
          TransactionsCompanion.insert(
            accountId: 1, // Default account for now
            bankConnectionId: Value(matchingConnection!.id),
            amount: parsed.amount,
            balanceAfter: Value(parsed.balanceAfter),
            type: parsed.type.toString(),
            title: Value(message.sender),
            description: Value(message.body),
            smsId: Value(message.id.toString()),
            createdAt: Value(message.date ?? DateTime.now()),
          ),
        );
        await _db.into(_db.smsMessages).insert(SmsMessagesCompanion.insert(
          smsId: message.id.toString(),
          sender: message.sender ?? '',
          body: message.body ?? '',
          receivedAt: message.date ?? DateTime.now(),
          processed: const Value(true),
          bankConnectionId: Value(matchingConnection!.id),
        ));
        if (msgIdStr != null) {
          processedSmsIds.add(msgIdStr); // Update in-memory cache with newly processed ID
        }
        newTransactions++;
      }
    }
    final String resultMessage;
    if (newTransactions == 0) {
      resultMessage = 'همگام‌سازی انجام شد';
    } else {
      resultMessage = 'همگام‌سازی انجام شد\n$newTransactions تراکنش جدید اضافه شد';
    }
    debugPrint(resultMessage);
    return resultMessage;
  }
}
