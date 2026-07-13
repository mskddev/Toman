import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'tables/accounts.dart';
import 'tables/transactions.dart';
import 'tables/sms_messages.dart';
import 'tables/bank_connections.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Accounts, Transactions, SmsMessages, BankConnections])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(connect());
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(bankConnections);
            await m.addColumn(transactions, transactions.bankConnectionId);
          }
          if (from < 3) {
            await m.addColumn(smsMessages, smsMessages.smsId);
          }
          if (from < 4) {
            await m.addColumn(transactions, transactions.balanceAfter);
          }
          if (from < 5) {
            await m.addColumn(smsMessages, smsMessages.bankConnectionId);
          }
        },
      );

  static QueryExecutor connect() {
    return driftDatabase(name: 'flow_db');
  }
}
