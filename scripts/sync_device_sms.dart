import 'dart:convert';
import 'dart:io';

void main() async {
  print('📲 Fetching SMS inbox from connected Android device/emulator...');
  
  // Run adb content query to query the device's telephony SMS inbox database
  final result = await Process.run('adb', [
    'shell',
    'content',
    'query',
    '--uri',
    'content://sms/inbox',
    '--projection',
    'address:body:date',
  ]);

  if (result.exitCode != 0) {
    print('❌ Failed to run adb. Make sure an Android emulator or device is connected, and adb is in your PATH.');
    print('Error: ${result.stderr}');
    exit(1);
  }

  final stdout = result.stdout as String;
  final lines = stdout.split('\n');
  final List<Map<String, String>> smsList = [];

  for (final line in lines) {
    if (line.trim().isEmpty) continue;
    
    // Parse the typical content query row output:
    // Row: 0 address=+989999987641, body=..., date=1690000000000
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

  if (smsList.isEmpty) {
    print('⚠️ No SMS messages found or failed to parse content query output.');
    print('Raw adb output sample:\n${stdout.take(500)}');
    exit(1);
  }

  // Save the list as a JSON test fixture
  final fixtureFile = File('test/fixtures/device_sms.json');
  await fixtureFile.parent.create(recursive: true);
  await fixtureFile.writeAsString(const JsonEncoder.withIndent('  ').convert(smsList));

  print('💾 Saved ${smsList.length} SMS messages to test/fixtures/device_sms.json');
  print('🚀 Run "flutter test test/device_sms_test.dart" to verify your parsers against them!');
}

extension StringExtension on String {
  String take(int n) => length <= n ? this : substring(0, n);
}
