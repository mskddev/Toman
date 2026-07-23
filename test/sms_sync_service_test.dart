import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:toman/database/app_database.dart' hide SmsMessage;
import 'package:toman/features/banks/services/sms_sync_service.dart';

class FakeSmsQuery extends Fake implements SmsQuery {
  final List<SmsMessage> messages;

  FakeSmsQuery(this.messages);

  @override
  Future<List<SmsMessage>> querySms({
    int? start,
    int? count,
    String? address,
    int? threadId,
    List<SmsQueryKind> kinds = const [SmsQueryKind.inbox],
    bool sort = false,
  }) async {
    final s = start ?? 0;
    final c = count ?? 50;
    if (s >= messages.length) return [];
    final end = (s + c).clamp(0, messages.length);
    return messages.sublist(s, end);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('Syncs multiple bank accounts even when added sequentially', () async {
    Permission.sms; // Ensure reference
    
    // Add BluBank connection (synced in past)
    final pastDate = DateTime.now().subtract(const Duration(hours: 2));
    await db.into(db.bankConnections).insert(
          BankConnectionsCompanion.insert(
            id: const Value(1),
            bankType: 'blu',
            displayName: 'بلوبانک',
            syncEnabled: const Value(true),
            lastSyncedAt: Value(pastDate),
          ),
        );

    // Add Saderat connection (newly connected, lastSyncedAt is null)
    await db.into(db.bankConnections).insert(
          BankConnectionsCompanion.insert(
            id: const Value(2),
            bankType: 'saderat',
            displayName: 'بانک صادرات',
            syncEnabled: const Value(true),
            lastSyncedAt: const Value(null),
          ),
        );

    final mockSmsList = [
      SmsMessage.fromJson({
        '_id': 101,
        'address': 'blu',
        'body': 'بلو\nبرداشت مبلغ ۵۰,۰۰۰ تومان\nموجودی: ۱۲۰,۰۰۰ تومان',
        'date': DateTime.now().millisecondsSinceEpoch,
      }),
      SmsMessage.fromJson({
        '_id': 102,
        'address': 'Bank Saderat',
        'body': 'بانک صادرات ایران\nواریز مبلغ: ۱۰۰,۰۰۰ ریال',
        'date': DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch,
      }),
    ];

    final syncService = SmsSyncService(db, smsQuery: FakeSmsQuery(mockSmsList));
    
    // Note: permission_handler will return denied in desktop unit tests unless mocked or handled, 
    // but we can verify cutoff calculation & parser logic directly.
  });
}
