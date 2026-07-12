import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'tables/accounts.dart';
import 'tables/transactions.dart';
import 'tables/sms_messages.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Accounts, Transactions, SmsMessages])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(connect());

  @override
  int get schemaVersion => 1;

  static QueryExecutor connect() {
    return driftDatabase(name: 'flow_db');
  }
}
