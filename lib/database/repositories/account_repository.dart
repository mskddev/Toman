import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/accounts.dart';

class AccountRepository {
  final AppDatabase _db;

  AccountRepository(this._db);

  Stream<List<Account>> watchAllAccounts() {
    return _db.select(_db.accounts).watch();
  }

  Future<int> createAccount(AccountsCompanion account) {
    return _db.into(_db.accounts).insert(account);
  }
}
