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
  int get schemaVersion => 9;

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
          if (from < 7) {
            await m.addColumn(transactions, transactions.direction);
            // Backfill direction from amount sign for existing rows
            await m.database.customStatement(
              'UPDATE transactions SET direction = CASE WHEN amount > 0 THEN \'income\' WHEN amount < 0 THEN \'expense\' END WHERE direction IS NULL',
            );
            await _migrateCategoriesV7();
          }
          if (from < 8) {
            // Remove mistaken "انتقال" category — transfer is a transaction type, not a category
            await (delete(categories)..where((c) => c.name.equals('انتقال'))).go();
          }
          if (from < 9) {
            try {
              await m.addColumn(transactions, transactions.note);
            } catch (_) {
              // Column may already exist
            }
          }
        },
        beforeOpen: (details) async {
          // Ensure note column exists on transactions table even if schema version migration was skipped
          try {
            await customStatement('ALTER TABLE transactions ADD COLUMN note TEXT;');
          } catch (_) {
            // Column already exists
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
      b.insert(categories, CategoriesCompanion.insert(name: 'اینترنت', icon: '🌐', color: 0xFF03A9F4, type: 'expense'));
      b.insert(categories, CategoriesCompanion.insert(name: 'حقوق', icon: '💼', color: 0xFF4CAF50, type: 'income'));
      b.insert(categories, CategoriesCompanion.insert(name: 'فریلنسری', icon: '💻', color: 0xFF673AB7, type: 'income'));
      b.insert(categories, CategoriesCompanion.insert(name: 'هدیه', icon: '🎁', color: 0xFFE91E63, type: 'income'));
      b.insert(categories, CategoriesCompanion.insert(name: 'سرمایه‌گذاری', icon: '📈', color: 0xFF009688, type: 'income'));
      b.insert(categories, CategoriesCompanion.insert(name: 'بازگشت وجه', icon: '↩️', color: 0xFF8BC34A, type: 'income'));
      b.insert(categories, CategoriesCompanion.insert(name: 'سایر', icon: '📌', color: 0xFF9E9E9E, type: 'both'));
    });
  }

  Future<void> _migrateCategoriesV7() async {
    final required = <String, Map<String, dynamic>>{
      'خوراکی': {'icon': '🍔', 'color': 0xFF4CAF50, 'type': 'expense'},
      'حمل و نقل': {'icon': '🚕', 'color': 0xFF2196F3, 'type': 'expense'},
      'خرید': {'icon': '🛍️', 'color': 0xFF607D8B, 'type': 'expense'},
      'اینترنت': {'icon': '🌐', 'color': 0xFF03A9F4, 'type': 'expense'},
      'قبض': {'icon': '📄', 'color': 0xFF795548, 'type': 'expense'},
      'بهداشت': {'icon': '💊', 'color': 0xFFE91E63, 'type': 'expense'},
      'سرگرمی': {'icon': '🎮', 'color': 0xFF9C27B0, 'type': 'expense'},
      'آموزش': {'icon': '📚', 'color': 0xFF00BCD4, 'type': 'expense'},
      'مسکن': {'icon': '🏠', 'color': 0xFFFF9800, 'type': 'expense'},
      'حقوق': {'icon': '💼', 'color': 0xFF4CAF50, 'type': 'income'},
      'فریلنسری': {'icon': '💻', 'color': 0xFF673AB7, 'type': 'income'},
      'هدیه': {'icon': '🎁', 'color': 0xFFE91E63, 'type': 'income'},
      'سرمایه‌گذاری': {'icon': '📈', 'color': 0xFF009688, 'type': 'income'},
      'بازگشت وجه': {'icon': '↩️', 'color': 0xFF8BC34A, 'type': 'income'},
      'سایر': {'icon': '📌', 'color': 0xFF9E9E9E, 'type': 'both'},
    };

    final existing = await (select(categories)..where((c) => c.name.isIn(required.keys))).get();
    final existingNames = existing.map((c) => c.name).toSet();

    for (final entry in required.entries) {
      if (!existingNames.contains(entry.key)) {
        await into(categories).insert(CategoriesCompanion.insert(
          name: entry.key,
          icon: entry.value['icon'] as String,
          color: entry.value['color'] as int,
          type: entry.value['type'] as String,
        ));
      }
    }
  }

  static QueryExecutor connect() {
    return driftDatabase(name: 'toman_db');
  }
}
