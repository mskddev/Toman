import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNull;

import 'package:drift/native.dart';
import 'package:toman/database/app_database.dart';
import 'package:toman/database/repositories/transaction_repository.dart';
import 'package:toman/features/export/services/transaction_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late TransactionRepository transactionRepo;
  late TransactionExportService exportService;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    transactionRepo = TransactionRepository(db);
    exportService = TransactionExportService(transactionRepo);

    // Seed default account if not present
    final existingAccount = await (db.select(db.accounts)..where((a) => a.id.equals(1))).getSingleOrNull();
    if (existingAccount == null) {
      await db.into(db.accounts).insert(
            AccountsCompanion.insert(
              id: const Value(1),
              name: 'حساب پیش‌فرض',
              type: 'bank',
            ),
          );
    }
  });

  tearDown(() async {
    await db.close();
  });

  test('Creates, reads, and updates transaction notes correctly', () async {
    final now = DateTime.now();

    // Insert transaction without note
    final id = await transactionRepo.insertTransaction(
      TransactionsCompanion.insert(
        accountId: 1,
        amount: -150000,
        type: 'expense',
        direction: const Value('expense'),
        title: const Value('رستوران'),
        categoryId: const Value(1),
        createdAt: Value(now),
      ),
    );

    var transactions = await transactionRepo.watchAllTransactions().first;
    expect(transactions.length, equals(1));
    expect(transactions.first.note, isNull);

    // Update with personal note
    await transactionRepo.updateTransaction(
      id,
      const TransactionsCompanion(
        note: Value('شام با دوستان در رستوران'),
      ),
    );

    transactions = await transactionRepo.watchAllTransactions().first;
    expect(transactions.first.note, equals('شام با دوستان در رستوران'));
  });

  test('Exports transactions to JSON and CSV with all required fields', () async {
    final now = DateTime.utc(2026, 7, 22, 14, 0, 0);
    final tempDir = Directory.systemTemp;

    // Insert two test transactions
    await transactionRepo.insertTransaction(
      TransactionsCompanion.insert(
        accountId: 1,
        amount: -250000,
        type: 'expense',
        direction: const Value('expense'),
        title: const Value('تعمیرات'),
        note: const Value('تعمیر موتور خودرو'),
        categoryId: const Value(1),
        createdAt: Value(now),
      ),
    );

    await transactionRepo.insertTransaction(
      TransactionsCompanion.insert(
        accountId: 1,
        amount: 5000000,
        type: 'income',
        direction: const Value('income'),
        title: const Value('حقوق'),
        note: const Value('حقوق ماهانه شرکت'),
        createdAt: Value(now.add(const Duration(hours: 1))),
      ),
    );

    // Test JSON export
    final jsonResult = await exportService.exportTransactions(ExportFormat.json, outputDir: tempDir, referenceDate: now);
    expect(jsonResult.count, equals(2));
    expect(jsonResult.file.existsSync(), isTrue);

    final jsonMap = jsonDecode(jsonResult.content) as Map<String, dynamic>;
    expect(jsonMap['metadata']['base_currency'], equals('IRT'));
    expect(jsonMap['metadata']['total_transactions'], equals(2));

    final jsonItems = jsonMap['transactions'] as List<dynamic>;
    expect(jsonItems.length, equals(2));

    final firstItem = jsonItems.first as Map<String, dynamic>;
    expect(firstItem['amount'], equals(5000000));
    expect(firstItem['currency'], equals('IRT'));
    expect(firstItem['direction'], equals('income'));
    expect(firstItem['description_note'], equals('حقوق ماهانه شرکت'));
    expect(firstItem['merchant_or_source'], equals('حقوق'));
    expect(firstItem['account'], equals('حساب پیش‌فرض'));

    // Test CSV export
    final csvResult = await exportService.exportTransactions(ExportFormat.csv, outputDir: tempDir, referenceDate: now);
    expect(csvResult.count, equals(2));
    expect(csvResult.file.existsSync(), isTrue);

    final csvLines = csvResult.content.trim().split('\n');
    expect(csvLines.length, equals(3)); // Header + 2 rows
    expect(csvLines[0], contains('Transaction ID'));
    expect(csvLines[0], contains('Description Note'));
    expect(csvLines[0], contains('Currency'));
    expect(csvLines[1], contains('حقوق ماهانه شرکت'));
    expect(csvLines[2], contains('تعمیر موتور خودرو'));
  });

  test('Filters transactions by period (current month, past 3/6/12 months)', () async {
    final refDate = DateTime.utc(2026, 7, 22, 12, 0, 0); // Mordad 1405
    final tempDir = Directory.systemTemp;

    // 1. Current month (July 2026 / Mordad 1405)
    await transactionRepo.insertTransaction(
      TransactionsCompanion.insert(
        accountId: 1,
        amount: -100000,
        type: 'expense',
        direction: const Value('expense'),
        title: const Value('تراکنش ماه جاری'),
        createdAt: Value(DateTime.utc(2026, 7, 20)),
      ),
    );

    // 2. 2 months ago (May 2026 / Ordibehesht 1405) -> within past 3 months
    await transactionRepo.insertTransaction(
      TransactionsCompanion.insert(
        accountId: 1,
        amount: -200000,
        type: 'expense',
        direction: const Value('expense'),
        title: const Value('تراکنش ۲ ماه قبل'),
        createdAt: Value(DateTime.utc(2026, 5, 15)),
      ),
    );

    // 3. 5 months ago (Feb 2026 / Bahman 1404) -> within past 6 months
    await transactionRepo.insertTransaction(
      TransactionsCompanion.insert(
        accountId: 1,
        amount: -300000,
        type: 'expense',
        direction: const Value('expense'),
        title: const Value('تراکنش ۵ ماه قبل'),
        createdAt: Value(DateTime.utc(2026, 2, 15)),
      ),
    );

    // 4. 10 months ago (Sept 2025 / Shahrivar 1404) -> within past 12 months
    await transactionRepo.insertTransaction(
      TransactionsCompanion.insert(
        accountId: 1,
        amount: 1000000,
        type: 'income',
        direction: const Value('income'),
        title: const Value('تراکنش ۱۰ ماه قبل'),
        createdAt: Value(DateTime.utc(2025, 9, 15)),
      ),
    );

    // Current month export
    final currentMonthResult = await exportService.exportTransactions(
      ExportFormat.json,
      period: ExportPeriod.currentMonth,
      outputDir: tempDir,
      referenceDate: refDate,
    );
    expect(currentMonthResult.count, equals(1));
    expect(currentMonthResult.file.path, contains('toman_transactions_2026_07.json'));

    // Past 3 months export
    final past3Result = await exportService.exportTransactions(
      ExportFormat.json,
      period: ExportPeriod.past3Months,
      outputDir: tempDir,
      referenceDate: refDate,
    );
    expect(past3Result.count, equals(2));

    // Past 6 months export
    final past6Result = await exportService.exportTransactions(
      ExportFormat.json,
      period: ExportPeriod.past6Months,
      outputDir: tempDir,
      referenceDate: refDate,
    );
    expect(past6Result.count, equals(3));

    // Past 12 months export
    final past12Result = await exportService.exportTransactions(
      ExportFormat.csv,
      period: ExportPeriod.past12Months,
      outputDir: tempDir,
      referenceDate: refDate,
    );
    expect(past12Result.count, equals(4));
    expect(past12Result.file.path, contains('toman_transactions_2026_07.csv'));
  });
}

