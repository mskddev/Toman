import '../app_database.dart';

class CategoryRepository {
  final AppDatabase _db;

  CategoryRepository(this._db);

  Stream<List<Category>> watchAll() {
    return _db.select(_db.categories).watch();
  }

  Future<List<Category>> getAll() async {
    return await _db.select(_db.categories).get();
  }

  Future<Category?> findById(int id) async {
    return await (_db.select(_db.categories)..where((c) => c.id.equals(id))).getSingleOrNull();
  }
}
