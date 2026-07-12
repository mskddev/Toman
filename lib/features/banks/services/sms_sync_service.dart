import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:drift/drift.dart'; // Need this for TransactionsCompanion, Value
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../parsers/bank_parser.dart';
import '../parsers/blu_parser.dart';

class SmsSyncService {
  final AppDatabase _db;
  final TransactionRepository _transactionRepository;
  final List<BankParser> _parsers = [BluParser()];

  SmsSyncService(this._db) : _transactionRepository = TransactionRepository(_db);

  Future<void> syncMessages() async {
    final permission = await Permission.sms.request();
    if (!permission.isGranted) return;

    final query = SmsQuery();
    final messages = await query.querySms(
      kinds: [SmsQueryKind.inbox],
      count: 50,
    );

    for (final message in messages) {
      // Check if already processed (this logic needs a join or select on sms_messages table)
      // For now, let's keep it simple as requested.
      
      for (final parser in _parsers) {
        if (parser.canParse(message.sender ?? '', message.body ?? '')) {
          final parsed = parser.parse(message.body ?? '');
          if (parsed != null) {
            // Insert transaction and mark SMS as processed
            await _transactionRepository.insertTransaction(
              TransactionsCompanion.insert(
                accountId: 1,
                amount: parsed.amount,
                type: parsed.type.toString(),
                title: Value(message.sender),
                description: Value(message.body),
                smsId: Value(message.id.toString()),
              ),
            );
          }
        }
      }
    }
  }
}
