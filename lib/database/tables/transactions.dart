import 'package:drift/drift.dart';
import 'accounts.dart';
import 'bank_connections.dart';
import 'categories.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().references(Accounts, #id)();
  IntColumn get bankConnectionId => integer().nullable().references(BankConnections, #id)();
  IntColumn get amount => integer()();
  IntColumn get balanceAfter => integer().nullable()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();
  TextColumn get type => text()();
  TextColumn get direction => text().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get smsId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

