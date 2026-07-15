import 'package:intl/intl.dart';
import '../../../database/app_database.dart';
import 'analytics_result.dart';
import 'analytics_types.dart';

class AnalyticsService {
  AnalyticsResult computeAnalytics(List<Transaction> transactions, DateTime now) {
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final thisMonthEnd = DateTime(now.year, now.month + 1, 1);
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);
    final lastMonthEnd = thisMonthStart;
    final weekAgo = now.subtract(const Duration(days: 7));

    int currentMonthIncome = 0;
    int currentMonthExpense = 0;
    int lastMonthExpense = 0;
    final Map<int, int> currentMonthCategoryTotals = {};
    final Map<int, int> previousMonthCategoryTotals = {};
    final Map<int, int> currentMonthCategoryCounts = {};
    final Map<String, DailyTotal> dailyTotals = {};
    final List<double> monthlyExpenses = [];
    final List<double> monthlyIncomes = [];
    final Map<String, int> weekExpenses = {};
    final Map<String, int> monthExpenses = {};
    final Map<String, int> yearExpenses = {};
    int noSpendDays = 0;

    for (final t in transactions) {
      final amount = t.amount;
      final absAmount = amount.abs();

      if (!t.createdAt.isBefore(thisMonthStart) && t.createdAt.isBefore(thisMonthEnd)) {
        if (amount > 0) {
          currentMonthIncome += amount;
        } else {
          currentMonthExpense += absAmount;
        }
        if (amount < 0 && t.categoryId != null) {
          currentMonthCategoryTotals[t.categoryId!] = (currentMonthCategoryTotals[t.categoryId!] ?? 0) + absAmount;
          currentMonthCategoryCounts[t.categoryId!] = (currentMonthCategoryCounts[t.categoryId!] ?? 0) + 1;
        }

        final dayKey = DateTime(t.createdAt.year, t.createdAt.month, t.createdAt.day);
        final key = dayKey.toIso8601String();
        final existing = dailyTotals[key];
        if (existing != null) {
          dailyTotals[key] = DailyTotal(
            date: dayKey,
            income: amount > 0 ? existing.income + amount : existing.income,
            expense: amount < 0 ? existing.expense + absAmount : existing.expense,
          );
        } else {
          dailyTotals[key] = DailyTotal(
            date: dayKey,
            income: amount > 0 ? amount : 0,
            expense: amount < 0 ? absAmount : 0,
          );
        }
      }

      if (!t.createdAt.isBefore(lastMonthStart) && t.createdAt.isBefore(lastMonthEnd)) {
        if (amount < 0) {
          lastMonthExpense += absAmount;
          if (t.categoryId != null) {
            previousMonthCategoryTotals[t.categoryId!] = (previousMonthCategoryTotals[t.categoryId!] ?? 0) + absAmount;
          }
        }
      }

      if (amount < 0) {
        final monthKey = '${t.createdAt.year}-${t.createdAt.month}';
        monthExpenses[monthKey] = (monthExpenses[monthKey] ?? 0) + absAmount;
        monthlyExpenses.add(absAmount.toDouble());
        if (t.createdAt.year == now.year) {
          yearExpenses['${t.createdAt.month}'] = (yearExpenses['${t.createdAt.month}'] ?? 0) + absAmount;
        }
      } else if (amount > 0) {
        monthlyIncomes.add(amount.toDouble());
      }

      if (t.createdAt.isAfter(weekAgo) && amount < 0) {
        final dayLabel = _formatDayLabel(t.createdAt);
        weekExpenses[dayLabel] = (weekExpenses[dayLabel] ?? 0) + absAmount;
      }
    }

    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final Set<int> daysWithActivity = {};
    for (final dt in dailyTotals.values) {
      if (dt.expense > 0 || dt.income > 0) {
        daysWithActivity.add(dt.date.day);
      }
    }
    for (int d = 1; d <= daysInMonth; d++) {
      if (d <= now.day && !daysWithActivity.contains(d)) {
        noSpendDays++;
      }
    }

    final weekData = weekExpenses.entries.map((e) => ChartDataPoint(label: e.key, value: e.value)).toList()
      ..sort((a, b) => a.label.compareTo(b.label));
    final monthEntries = monthExpenses.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    final monthData = monthEntries.take(6).map((e) {
      final parts = e.key.split('-');
      return ChartDataPoint(label: _formatMonthLabel(int.parse(parts[0]), int.parse(parts[1])), value: e.value);
    }).toList();
    final yearData = List.generate(now.month, (i) {
      final month = i + 1;
      return ChartDataPoint(label: _formatMonthLabel(now.year, month), value: yearExpenses['$month'] ?? 0);
    });

    final categories = transactions
        .where((t) => t.categoryId != null && !t.createdAt.isBefore(thisMonthStart) && t.createdAt.isBefore(thisMonthEnd) && t.amount < 0)
        .fold<Map<int, int>>({}, (map, t) {
      map[t.categoryId!] = (map[t.categoryId!] ?? 0) + t.amount.abs();
      return map;
    })
        .entries
        .map((e) => CategorySummary(categoryId: e.key, categoryName: '', categoryIcon: '', color: 0xFF9E9E9E, total: e.value, count: currentMonthCategoryCounts[e.key] ?? 0))
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));

    final savingRate = currentMonthIncome > 0 ? ((currentMonthIncome - currentMonthExpense) / currentMonthIncome * 100).round() : 0;

    final expenseConsistency = monthlyExpenses.length > 1
        ? _coefficientOfVariation(monthlyExpenses)
        : 1.0;
    final incomeStability = monthlyIncomes.length > 1
        ? _coefficientOfVariation(monthlyIncomes)
        : 1.0;

    return AnalyticsResult(
      currentMonthIncome: currentMonthIncome,
      currentMonthExpense: currentMonthExpense,
      lastMonthExpense: lastMonthExpense,
      savingRate: savingRate,
      expenseConsistency: expenseConsistency,
      incomeStability: incomeStability,
      hasEmergencyFund: false,
      currentMonthCategories: categories,
      previousMonthCategoryTotals: previousMonthCategoryTotals,
      allCategories: categories,
      weekData: weekData,
      monthData: monthData,
      yearData: yearData,
      dailyTotals: dailyTotals.values.toList()..sort((a, b) => a.date.compareTo(b.date)),
      noSpendDays: noSpendDays,
    );
  }

  String _formatDayLabel(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }

  String _formatMonthLabel(int year, int month) {
    return DateFormat('MMM', 'fa').format(DateTime(year, month));
  }

  double _coefficientOfVariation(List<double> values) {
    if (values.isEmpty) return 1.0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    if (mean == 0) return 1.0;
    final variance = values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / values.length;
    return variance / mean;
  }
}
