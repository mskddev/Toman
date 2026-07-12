import 'package:drift/drift.dart';

class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get type => text()(); // bank, cash, gold, crypto, investment
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
