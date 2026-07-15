import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'tables/accounts.dart';
import 'tables/transactions.dart';
import 'tables/sms_messages.dart';
import 'tables/bank_connections.dart';
import 'tables/categories.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Accounts, Transactions, SmsMessages, BankConnections, Categories])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(connect());
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          if ((await select(categories).get()).isEmpty) {
            await _seedCategories();
          }
        },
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
          if (from < 6) {
            await m.createTable(categories);
            await m.addColumn(transactions, transactions.categoryId);
            await _seedCategories();
          }
        },
      );

  Future<void> _seedCategories() async {
    await batch((b) {
      b.insert(categories, CategoriesCompanion.insert(name: 'خوراکی', icon: '🍔', color: 0xFF4CAF50, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'حمل و نقل', icon: '🚕', color: 0xFF2196F3, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'سرگرمی', icon: '🎮', color: 0xFF9C27B0, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'مسکن', icon: '🏠', color: 0xFFFF9800, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'بهداشت', icon: '💊', color: 0xFFE91E63, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'آموزش', icon: '📚', color: 0xFF00BCD4, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'قبض', icon: '📄', color: 0xFF795548, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'خرید', icon: '🛍️', color: 0xFF607D8B, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'حقوق', icon: '💼', color: 0xFF4CAF50, type: 'income'));
      b.insert(categories, CategoriesCompanion.insert(name: 'سایر', icon: '📌', color: 0xFF9E9E9E, type: 'both'));
    });
  }

  static QueryExecutor connect() {
    return driftDatabase(name: 'flow_db');
  }
}
