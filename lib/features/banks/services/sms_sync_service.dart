import 'package:flutter/foundation.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:drift/drift.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../parsers/bank_parser.dart';
import '../parsers/blu_parser.dart';

class SmsSyncService {
  final AppDatabase _db;
  final TransactionRepository _transactionRepository;
  final List<BankParser> _parsers = [BluParser()];

  SmsSyncService(this._db) : _transactionRepository = TransactionRepository(_db);

  Future<String> syncMessages() async {
    final permission = await Permission.sms.request();
    if (!permission.isGranted) return 'Permission denied';

    // Get active bank connections
    final connections = await _db.select(_db.bankConnections).get();
    if (connections.isEmpty) return 'No active connections';

    final query = SmsQuery();
    final messages = await query.querySms(
      kinds: [SmsQueryKind.inbox],
      count: 500, // Increased to 500
    );

    int newTransactions = 0;
    int skippedMessages = 0;
    int processedMessages = 0;

    for (final message in messages) {
      final alreadyProcessed = await (_db.select(_db.smsMessages)
            ..where((t) => t.smsId.equals(message.id.toString())))
          .get();
      if (alreadyProcessed.isNotEmpty) {
        skippedMessages++;
        continue;
      }

      bool matched = false;
      for (final connection in connections) {
        if (matched) break; // If already matched to a connection, stop
        
        for (final parser in _parsers) {
          if (parser.bankType == connection.bankType &&
              parser.canParse(message.sender ?? '', message.body ?? '')) {
            matched = true;
            processedMessages++;
            debugPrint('Parsing SMS from ${message.sender}: ${message.body}');
            final parsed = parser.parse(message.body ?? '');
            if (parsed != null) {
              await _transactionRepository.insertTransaction(
                TransactionsCompanion.insert(
                  accountId: 1, // Default account for now
                  bankConnectionId: Value(connection.id),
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
              ));
              newTransactions++;
            }
            break; // Stop parsing this message with other parsers
          }
        }
      }
      if (!matched) {
        skippedMessages++;
      }
    }
    final resultMessage = 'Sync complete: $newTransactions new transactions added from ${messages.length} messages checked.';
    debugPrint(resultMessage);
    return resultMessage;
  }
}
