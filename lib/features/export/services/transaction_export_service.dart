import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../../core/utils/jalali_utils.dart';
import '../../../database/repositories/transaction_repository.dart';

enum ExportFormat { csv, json }

enum ExportPeriod {
  currentMonth,
  past3Months,
  past6Months,
  past12Months,
}

extension ExportPeriodX on ExportPeriod {
  String get label {
    switch (this) {
      case ExportPeriod.currentMonth:
        return 'ماه جاری';
      case ExportPeriod.past3Months:
        return '۳ ماه گذشته';
      case ExportPeriod.past6Months:
        return '۶ ماه گذشته';
      case ExportPeriod.past12Months:
        return '۱۲ ماه گذشته (یک سال)';
    }
  }

  String get code {
    switch (this) {
      case ExportPeriod.currentMonth:
        return 'current_month';
      case ExportPeriod.past3Months:
        return 'past_3_months';
      case ExportPeriod.past6Months:
        return 'past_6_months';
      case ExportPeriod.past12Months:
        return 'past_12_months';
    }
  }
}

class ExportResult {
  final File file;
  final String content;
  final ExportFormat format;
  final ExportPeriod period;
  final int count;

  ExportResult({
    required this.file,
    required this.content,
    required this.format,
    required this.period,
    required this.count,
  });
}

class TransactionExportService {
  final TransactionRepository _transactionRepository;

  TransactionExportService(this._transactionRepository);

  static DateTime getStartDateForPeriod(ExportPeriod period, {DateTime? referenceDate}) {
    final ref = referenceDate ?? DateTime.now();
    final jRef = Jalali.fromDateTime(ref);

    switch (period) {
      case ExportPeriod.currentMonth:
        return Jalali(jRef.year, jRef.month, 1).toDateTime();
      case ExportPeriod.past3Months:
        int year = jRef.year;
        int month = jRef.month - 2;
        while (month <= 0) {
          month += 12;
          year -= 1;
        }
        return Jalali(year, month, 1).toDateTime();
      case ExportPeriod.past6Months:
        int year = jRef.year;
        int month = jRef.month - 5;
        while (month <= 0) {
          month += 12;
          year -= 1;
        }
        return Jalali(year, month, 1).toDateTime();
      case ExportPeriod.past12Months:
        int year = jRef.year - 1;
        int month = jRef.month;
        return Jalali(year, month, 1).toDateTime();
    }
  }

  Future<ExportResult> exportTransactions(
    ExportFormat format, {
    ExportPeriod period = ExportPeriod.currentMonth,
    Directory? outputDir,
    DateTime? referenceDate,
  }) async {
    final startDate = getStartDateForPeriod(period, referenceDate: referenceDate);
    final list = await _transactionRepository.getTransactionsWithDetails(startDate: startDate);

    if (format == ExportFormat.json) {
      return await _exportJson(list, period: period, startDate: startDate, outputDir: outputDir, referenceDate: referenceDate);
    } else {
      return await _exportCsv(list, period: period, startDate: startDate, outputDir: outputDir, referenceDate: referenceDate);
    }
  }

  Future<ExportResult> _exportJson(
    List<TransactionWithDetails> list, {
    required ExportPeriod period,
    required DateTime startDate,
    Directory? outputDir,
    DateTime? referenceDate,
  }) async {
    final refNow = referenceDate ?? DateTime.now();
    int totalIncome = 0;
    int totalExpense = 0;
    final categoryTotals = <String, int>{};

    final items = list.map((item) {
      final t = item.transaction;
      final direction = t.direction ?? (t.amount >= 0 ? 'income' : 'expense');
      final amountAbs = t.amount.abs();
      if (t.amount >= 0 || direction == 'income') {
        totalIncome += amountAbs;
      } else {
        totalExpense += amountAbs;
      }

      final noteText = (t.note != null && t.note!.isNotEmpty)
          ? t.note
          : (t.description != null && t.description!.isNotEmpty ? t.description : null);

      String merchantOrSource = '';
      if (item.bankConnection != null) {
        merchantOrSource = item.bankConnection!.displayName;
      } else if (t.title != null && t.title!.isNotEmpty) {
        merchantOrSource = t.title!;
      } else {
        merchantOrSource = 'Default Bank';
      }

      final accountName = item.account?.name ?? 'حساب پیش‌فرض';
      final categoryName = item.category?.name ?? 'بدون دسته‌بندی';

      categoryTotals[categoryName] = (categoryTotals[categoryName] ?? 0) + amountAbs;

      return {
        'id': t.id,
        'datetime': t.createdAt.toUtc().toIso8601String(),
        'jalali_date': formatJalaliDateTime(t.createdAt),
        'amount': t.amount,
        'currency': 'IRT',
        'direction': direction,
        'category': categoryName,
        'description_note': noteText ?? '',
        'merchant_or_source': merchantOrSource,
        'account': accountName,
        'created_at': t.createdAt.toUtc().toIso8601String(),
      };
    }).toList();

    final data = {
      'metadata': {
        'app': 'Toman Personal Finance',
        'export_timestamp': refNow.toUtc().toIso8601String(),
        'export_period': period.code,
        'period_start_date': startDate.toUtc().toIso8601String(),
        'base_currency': 'IRT',
        'total_transactions': items.length,
        'total_income': totalIncome,
        'total_expense': totalExpense,
        'net_flow': totalIncome - totalExpense,
        'category_breakdown': categoryTotals,
        'schema_version': '1.0',
      },
      'transactions': items,
    };

    final jsonString = const JsonEncoder.withIndent('  ').convert(data);

    final dir = outputDir ?? await getApplicationDocumentsDirectory();
    final filename = 'toman_transactions_${DateFormat('yyyy_MM').format(refNow)}.json';
    final file = File('${dir.path}/$filename');
    await file.writeAsString(jsonString);

    return ExportResult(
      file: file,
      content: jsonString,
      format: ExportFormat.json,
      period: period,
      count: items.length,
    );
  }

  Future<ExportResult> _exportCsv(
    List<TransactionWithDetails> list, {
    required ExportPeriod period,
    required DateTime startDate,
    Directory? outputDir,
    DateTime? referenceDate,
  }) async {
    final refNow = referenceDate ?? DateTime.now();
    final StringBuffer buffer = StringBuffer();

    // Headers
    buffer.writeln(
      'Transaction ID,Date Time,Jalali Date,Amount,Currency,Direction,Category,Description Note,Merchant Source,Account,Created Timestamp',
    );

    for (final item in list) {
      final t = item.transaction;
      final direction = t.direction ?? (t.amount >= 0 ? 'income' : 'expense');
      final noteText = (t.note != null && t.note!.isNotEmpty)
          ? t.note
          : (t.description != null && t.description!.isNotEmpty ? t.description : null);

      String merchantOrSource = '';
      if (item.bankConnection != null) {
        merchantOrSource = item.bankConnection!.displayName;
      } else if (t.title != null && t.title!.isNotEmpty) {
        merchantOrSource = t.title!;
      } else {
        merchantOrSource = 'Default Bank';
      }

      final accountName = item.account?.name ?? 'حساب پیش‌فرض';
      final categoryName = item.category?.name ?? 'بدون دسته‌بندی';

      final row = [
        t.id.toString(),
        t.createdAt.toUtc().toIso8601String(),
        formatJalaliDateTime(t.createdAt),
        t.amount.toString(),
        'IRT',
        direction,
        categoryName,
        noteText ?? '',
        merchantOrSource,
        accountName,
        t.createdAt.toUtc().toIso8601String(),
      ];

      buffer.writeln(row.map(_escapeCsvField).join(','));
    }

    final csvString = buffer.toString();
    final dir = outputDir ?? await getApplicationDocumentsDirectory();
    final filename = 'toman_transactions_${DateFormat('yyyy_MM').format(refNow)}.csv';
    final file = File('${dir.path}/$filename');
    await file.writeAsString(csvString);

    return ExportResult(
      file: file,
      content: csvString,
      format: ExportFormat.csv,
      period: period,
      count: list.length,
    );
  }

  String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  Future<String?> saveExportFile(ExportResult result) async {
    final bytes = Uint8List.fromList(utf8.encode(result.content));
    final fileName = 'toman_transactions_${DateFormat('yyyy_MM').format(DateTime.now())}';
    final ext = result.format == ExportFormat.json ? 'json' : 'csv';
    final mimeType = result.format == ExportFormat.json ? MimeType.json : MimeType.csv;

    return await FileSaver.instance.saveAs(
      name: fileName,
      bytes: bytes,
      fileExtension: ext,
      mimeType: mimeType,
    );
  }

  Future<void> shareExportFile(ExportResult result) async {
    final xFile = XFile(result.file.path);
    await Share.shareXFiles(
      [xFile],
      text: 'خروجی تراکنش‌های اپلیکیشن Toman',
    );
  }
}
