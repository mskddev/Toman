import 'package:drift/drift.dart';

class BankConnections extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get bankType => text()();
  TextColumn get displayName => text()();
  BoolColumn get syncEnabled => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
