import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:toman/database/app_database.dart';
import 'package:toman/features/home/home_screen.dart';
import 'package:toman/main.dart';

void main() {
  testWidgets('App main screen pumps successfully with in-memory database', (WidgetTester tester) async {
    await initializeDateFormatting('fa');
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
        ],
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );

    // Verify that the title "موجودی" (Balance in Persian) is rendered on the HomeScreen
    expect(find.text('موجودی'), findsOneWidget);

    // Verify that the default state has no active bank connections (displays ghost "اتصال حساب" card)
    expect(find.text('اتصال حساب'), findsOneWidget);

    await db.close();
  });
}
