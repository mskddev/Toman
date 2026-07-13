import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:provider/provider.dart';
import 'package:flow/database/app_database.dart';
import 'package:flow/features/home/home_screen.dart';

void main() {
  testWidgets('App main screen pumps successfully with in-memory database', (WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      Provider<AppDatabase>(
        create: (_) => db,
        dispose: (_, db) => db.close(),
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );

    // Verify that the title "موجودی" (Balance in Persian) is rendered on the HomeScreen
    expect(find.text('موجودی'), findsOneWidget);

    // Verify that the default state has no active bank connections (displays ghost "Connect Bank" card)
    expect(find.text('Connect Bank'), findsOneWidget);

    await db.close();
  });
}
