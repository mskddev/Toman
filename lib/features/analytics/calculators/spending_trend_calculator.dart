import 'package:intl/intl.dart';
import '../../../database/app_database.dart';
import '../models/trend_data.dart';

class SpendingTrendCalculator {
  List<ChartDataPoint> computeWeekData(List<Transaction> transactions, DateTime now) {
    final weekAgo = now.subtract(const Duration(days: 7));
    final Map<String, int> weekExpenses = {};

    for (final t in transactions) {
      if (t.createdAt.isAfter(weekAgo) && t.amount < 0) {
        final dayLabel = _formatDayLabel(t.createdAt);
        weekExpenses[dayLabel] = (weekExpenses[dayLabel] ?? 0) + t.amount.abs();
      }
    }

    return weekExpenses.entries
        .map((e) => ChartDataPoint(label: e.key, value: e.value))
        .toList()
      ..sort((a, b) => a.label.compareTo(b.label));
  }

  List<ChartDataPoint> computeMonthData(List<Transaction> transactions, DateTime now) {
    final Map<String, int> monthExpenses = {};

    for (final t in transactions) {
      if (t.amount < 0) {
        final monthKey = '${t.createdAt.year}-${t.createdAt.month}';
        monthExpenses[monthKey] = (monthExpenses[monthKey] ?? 0) + t.amount.abs();
      }
    }

    final entries = monthExpenses.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));

    return entries.take(6).map((e) {
      final parts = e.key.split('-');
      return ChartDataPoint(
        label: _formatMonthLabel(int.parse(parts[0]), int.parse(parts[1])),
        value: e.value,
      );
    }).toList();
  }

  List<ChartDataPoint> computeYearData(List<Transaction> transactions, DateTime now) {
    final Map<String, int> yearExpenses = {};

    for (final t in transactions) {
      if (t.amount < 0 && t.createdAt.year == now.year) {
        final key = '${t.createdAt.month}';
        yearExpenses[key] = (yearExpenses[key] ?? 0) + t.amount.abs();
      }
    }

    return List.generate(now.month, (i) {
      final month = i + 1;
      return ChartDataPoint(
        label: _formatMonthLabel(now.year, month),
        value: yearExpenses['$month'] ?? 0,
      );
    });
  }

  String _formatDayLabel(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }

  String _formatMonthLabel(int year, int month) {
    return DateFormat('MMM', 'fa').format(DateTime(year, month));
  }
}
