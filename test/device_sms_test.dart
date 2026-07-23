import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:toman/features/banks/parsers/blu_parser.dart';
import 'package:toman/features/banks/parsers/saderat_parser.dart';
import 'package:toman/features/banks/models/parsed_transaction.dart';

void main() {
  test('Run parsers against dynamic device SMS database', () async {
    print('📲 Querying SMS inbox directly from connected Android emulator/device...');
    
    ProcessResult? result;
    try {
      result = await Process.run('adb', [
        'shell',
        'content',
        'query',
        '--uri',
        'content://sms/inbox',
        '--projection',
        'address:body:date',
      ]);
    } catch (e) {
      // adb command not found/installed
    }

    List<Map<String, String>> smsList = [];

    if (result != null && result.exitCode == 0) {
      final stdout = result.stdout as String;
      final lines = stdout.split('\n');
      for (final line in lines) {
        if (line.trim().isEmpty) continue;
        try {
          final addrIdx = line.indexOf('address=');
          final bodyIdx = line.indexOf(', body=');
          final dateIdx = line.indexOf(', date=');

          if (addrIdx != -1 && bodyIdx != -1 && dateIdx != -1) {
            final address = line.substring(addrIdx + 8, bodyIdx);
            final body = line.substring(bodyIdx + 7, dateIdx);
            final dateStr = line.substring(dateIdx + 7).trim();
            smsList.add({
              'sender': address,
              'body': body,
              'date': dateStr,
            });
          }
        } catch (e) {
          // Skip malformed rows
        }
      }
      
      // Update cached fixture with current inbox snapshot
      final fixtureFile = File('test/fixtures/device_sms.json');
      await fixtureFile.parent.create(recursive: true);
      await fixtureFile.writeAsString(const JsonEncoder.withIndent('  ').convert(smsList));
      print('💾 Synced and cached ${smsList.length} SMS messages to test/fixtures/device_sms.json');
    } else {
      print('ℹ️ No active Android device connected or adb not found. Falling back to cached device_sms.json...');
      final file = File('test/fixtures/device_sms.json');
      if (file.existsSync()) {
        final rawJson = file.readAsStringSync();
        final decoded = jsonDecode(rawJson) as List<dynamic>;
        smsList = decoded.map((e) => Map<String, String>.from(e as Map)).toList();
      } else {
        print('⚠️ No active device connected and no cached SMS file found. Skipping.');
        return;
      }
    }

    final parsers = [BluParser(), SaderatParser()];
    int matchedCount = 0;

    for (final sms in smsList) {
      final sender = sms['sender'] ?? '';
      final body = sms['body'] ?? '';
      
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
