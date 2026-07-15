import 'package:drift/drift.dart';

class SmsMessages extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get smsId => text()();
  TextColumn get sender => text()();
  TextColumn get body => text()();
  DateTimeColumn get receivedAt => dateTime()();
  BoolColumn get processed => boolean().withDefault(const Constant(false))();
  IntColumn get bankConnectionId => integer().nullable()();
}
