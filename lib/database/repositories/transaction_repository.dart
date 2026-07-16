import 'package:drift/drift.dart';
import '../app_database.dart';
import '../../features/analytics/models/category_summary.dart';
import '../../features/analytics/models/trend_data.dart';

class MonthlySummary {
  final int income;
  final int expense;
  final int count;

  MonthlySummary({required this.income, required this.expense, required this.count});
}

class TransactionRepository {
  final AppDatabase _db;

  TransactionRepository(this._db);

  Stream<int?> watchTotalBalance() {
    final query = _db.select(_db.transactions).join([
      innerJoin(
        _db.bankConnections,
        _db.bankConnections.id.equalsExp(_db.transactions.bankConnectionId),
      )
    ]);

    return query.watch().map((rows) {
      final transactions = rows.map((row) => row.readTable(_db.transactions)).toList();

      // Order transactions by createdAt DESC, id DESC
      transactions.sort((a, b) {
        final cmp = b.createdAt.compareTo(a.createdAt);
        if (cmp != 0) return cmp;
        return b.id.compareTo(a.id);
      });

      final balances = <String, int>{};
      final foundBase = <String, bool>{};

      for (final t in transactions) {
        final key = 'bank_${t.bankConnectionId}';
            
        if (foundBase[key] == true) continue;

        if (t.balanceAfter != null) {
          balances[key] = (balances[key] ?? 0) + t.balanceAfter!;
          foundBase[key] = true;
        } else {
          balances[key] = (balances[key] ?? 0) + t.amount;
        }
      }

      int total = 0;
      for (final b in balances.values) {
        total += b;
      }
      return total;
    });
  }

  Stream<int?> watchBalanceByConnectionId(int connectionId) {
    return (_db.select(_db.transactions)
          ..where((t) => t.bankConnectionId.equals(connectionId))
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc)
          ]))
        .watch()
        .map((transactions) {
      int balance = 0;
      for (final t in transactions) {
        if (t.balanceAfter != null) {
          balance += t.balanceAfter!;
          break;
        } else {
          balance += t.amount;
        }
      }
      return balance;
    });
  }

  Future<int> insertTransaction(TransactionsCompanion transaction) {
    return _db.into(_db.transactions).insert(transaction);
  }

  Future<void> updateTransaction(int id, TransactionsCompanion transaction) {
    return (_db.update(_db.transactions)..where((t) => t.id.equals(id))).write(transaction);
  }

  Stream<List<Transaction>> watchAllTransactions() {
    return (_db.select(_db.transactions)
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc)
          ]))
        .watch();
  }

  Stream<List<Transaction>> watchTransactionsSince(DateTime start) {
    return (_db.select(_db.transactions)
          ..where((t) => t.createdAt.isBiggerOrEqualValue(start))
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
            (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc)
          ]))
        .watch();
  }

  Future<MonthlySummary> getMonthlySummary(int year, int month) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    final all = await _db.select(_db.transactions).get();
    final transactions = all.where((t) => !t.createdAt.isBefore(start) && t.createdAt.isBefore(end)).toList();

    int income = 0;
    int expense = 0;
    for (final t in transactions) {
      if (t.amount > 0) {
        income += t.amount;
      } else {
        expense += t.amount.abs();
      }
    }
    return MonthlySummary(income: income, expense: expense, count: transactions.length);
  }

  Future<MonthlySummary> getSummaryBetween(DateTime start, DateTime end) async {
    final all = await _db.select(_db.transactions).get();
    final transactions = all.where((t) => !t.createdAt.isBefore(start) && t.createdAt.isBefore(end)).toList();

    int income = 0;
    int expense = 0;
    for (final t in transactions) {
      if (t.amount > 0) {
        income += t.amount;
      } else {
        expense += t.amount.abs();
      }
    }
    return MonthlySummary(income: income, expense: expense, count: transactions.length);
  }

  Future<List<CategorySummary>> getCategoryBreakdown(DateTime start, DateTime end) async {
    final all = await _db.select(_db.transactions).get();
    final transactions = all.where((t) => !t.createdAt.isBefore(start) && t.createdAt.isBefore(end) && t.amount < 0).toList();

    final categories = await _db.select(_db.categories).get();
    final catMap = {for (final c in categories) c.id: c};

    final Map<int, int> totals = {};
    final Map<int, int> counts = {};

    for (final t in transactions) {
      final catId = t.categoryId ?? 10;
      totals[catId] = (totals[catId] ?? 0) + t.amount.abs();
      counts[catId] = (counts[catId] ?? 0) + 1;
    }

    final results = <CategorySummary>[];
    for (final entry in totals.entries) {
      final cat = catMap[entry.key];
      results.add(CategorySummary(
        categoryId: entry.key,
        categoryName: cat?.name ?? 'سایر',
        categoryIcon: cat?.icon ?? '📌',
        color: cat?.color ?? 0xFF9E9E9E,
        total: entry.value,
        count: counts[entry.key] ?? 0,
      ));
    }
    results.sort((a, b) => b.total.compareTo(a.total));
    return results;
  }

  Future<List<DailyTotal>> getDailyTotals(DateTime start, DateTime end) async {
    final all = await _db.select(_db.transactions).get();
    final transactions = all.where((t) => !t.createdAt.isBefore(start) && t.createdAt.isBefore(end)).toList();

    final Map<String, DailyTotal> dayMap = {};
    for (final t in transactions) {
      final dayKey = DateTime(t.createdAt.year, t.createdAt.month, t.createdAt.day);
      final key = dayKey.toIso8601String();
      final existing = dayMap[key];
      if (existing != null) {
        if (t.amount > 0) {
          dayMap[key] = DailyTotal(date: dayKey, income: existing.income + t.amount, expense: existing.expense);
        } else {
          dayMap[key] = DailyTotal(date: dayKey, income: existing.income, expense: existing.expense + t.amount.abs());
        }
      } else {
        dayMap[key] = DailyTotal(
          date: dayKey,
          income: t.amount > 0 ? t.amount : 0,
          expense: t.amount < 0 ? t.amount.abs() : 0,
        );
      }
    }
    return dayMap.values.toList()..sort((a, b) => a.date.compareTo(b.date));
  }
}
