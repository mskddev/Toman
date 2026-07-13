import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:provider/provider.dart';
import 'package:flow/database/app_database.dart';
import 'package:flow/features/home/home_screen.dart';
import 'package:flow/main.dart';

void main() {
  testWidgets('App main screen pumps successfully with in-memory database', (WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppDatabase>(
            create: (_) => db,
            dispose: (_, db) => db.close(),
          ),
          ChangeNotifierProvider<ThemeProvider>(
            create: (_) => ThemeProvider(),
          ),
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
