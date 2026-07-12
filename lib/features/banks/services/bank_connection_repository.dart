import 'package:drift/drift.dart';
import '../../../database/app_database.dart';
import '../../../database/tables/bank_connections.dart';

class BankConnectionRepository {
  final AppDatabase _db;

  BankConnectionRepository(this._db);

  Stream<List<BankConnection>> watchConnections() {
    return _db.select(_db.bankConnections).watch();
  }

  Future<int> createConnection(BankConnectionsCompanion connection) {
    return _db.into(_db.bankConnections).insert(connection);
  }

  Future<void> updateSyncStatus(int id, bool enabled) async {
    await (_db.update(_db.bankConnections)..where((t) => t.id.equals(id)))
        .write(BankConnectionsCompanion(syncEnabled: Value(enabled)));
  }
}
