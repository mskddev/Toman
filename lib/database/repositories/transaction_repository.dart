import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/transactions.dart';

class TransactionRepository {
  final AppDatabase _db;

  TransactionRepository(this._db);

  Stream<int?> watchTotalBalance() {
    final query = _db.selectOnly(_db.transactions);
    final sum = _db.transactions.amount.sum();
    query.addColumns([sum]);
    
    return query.map((row) => row.read(sum)).watchSingle();
  }

  Future<int> insertTransaction(TransactionsCompanion transaction) {
    return _db.into(_db.transactions).insert(transaction);
  }
}
