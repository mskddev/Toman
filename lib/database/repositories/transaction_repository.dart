import 'package:drift/drift.dart';
import '../app_database.dart';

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
}