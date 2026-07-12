import 'package:drift/drift.dart';
import 'accounts.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get amount => integer()(); // Positive or negative
  TextColumn get type => text()(); // income, expense, transferIn, transferOut
  TextColumn get title => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get smsId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
