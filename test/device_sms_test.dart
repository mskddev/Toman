import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flow/features/banks/parsers/blu_parser.dart';
import 'package:flow/features/banks/parsers/saderat_parser.dart';
import 'package:flow/features/banks/models/parsed_transaction.dart';

void main() {
  test('Run parsers against synced device SMS database', () {
    final file = File('test/fixtures/device_sms.json');
    if (!file.existsSync()) {
      print('ℹ️ No synced device SMS found at test/fixtures/device_sms.json. Skipping.');
      return;
    }

    final rawJson = file.readAsStringSync();
    final List<dynamic> smsList = jsonDecode(rawJson);
    
    final parsers = [BluParser(), SaderatParser()];
    int matchedCount = 0;

    for (final sms in smsList) {
      final sender = sms['sender'] as String? ?? '';
      final body = sms['body'] as String? ?? '';
      
      for (final parser in parsers) {
        if (parser.canParse(sender, body)) {
          matchedCount++;
          final parsed = parser.parse(body);
          expect(parsed, isNotNull, reason: 'Parser ${parser.bankType} failed to parse body: "$body"');
          print('✅ Parsed ${parser.bankType} transaction: ${parsed!.amount} Tomans (Balance after: ${parsed.balanceAfter})');
        }
      }
    }
    
    print('🎉 Verified $matchedCount real bank transactions from device successfully!');
  });
}
