import '../models/parsed_transaction.dart';

abstract class BankParser {
  String get bankType;
  bool canParse(String sender, String body);
  ParsedTransaction? parse(String body);
}
