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

  Future<int> syncMessages() async {
    final permission = await Permission.sms.request();
    if (!permission.isGranted) return 0;

    // Get active bank connections
    final connections = await _db.select(_db.bankConnections).get();
    if (connections.isEmpty) return 0;

    // For now, sync using the first active connection found
    final connection = connections.first;
    final accountId = 1; // Simplification

    final query = SmsQuery();
    final messages = await query.querySms(
      kinds: [SmsQueryKind.inbox],
      count: 100,
    );

    int newTransactions = 0;

    for (final message in messages) {
      final alreadyProcessed = await (_db.select(_db.smsMessages)
            ..where((t) => t.smsId.equals(message.id.toString())))
          .get();
      if (alreadyProcessed.isNotEmpty) continue;

      for (final parser in _parsers) {
        if (parser.bankType == connection.bankType &&
            parser.canParse(message.sender ?? '', message.body ?? '')) {
          debugPrint('Parsing SMS from ${message.sender}: ${message.body}');
          final parsed = parser.parse(message.body ?? '');
          if (parsed != null) {
            await _transactionRepository.insertTransaction(
              TransactionsCompanion.insert(
                accountId: accountId,
                bankConnectionId: Value(connection.id),
                amount: parsed.amount,
                type: parsed.type.toString(),
                title: Value(message.sender),
                description: Value(message.body),
                smsId: Value(message.id.toString()),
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
        }
      }
    }
    debugPrint('Sync complete. Added $newTransactions new transactions.');
    return newTransactions;
  }
}
