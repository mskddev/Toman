import '../../../database/app_database.dart';
import '../models/trend_data.dart';

class CalendarResult {
  final List<DailyTotal> dailyTotals;
  final int noSpendDays;

  CalendarResult({required this.dailyTotals, required this.noSpendDays});
}

class CalendarCalculator {
  CalendarResult compute(List<Transaction> transactions, DateTime now) {
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final thisMonthEnd = DateTime(now.year, now.month + 1, 1);

    final Map<String, DailyTotal> dailyTotals = {};

    for (final t in transactions) {
      if (!t.createdAt.isBefore(thisMonthStart) && t.createdAt.isBefore(thisMonthEnd)) {
        final dayKey = DateTime(t.createdAt.year, t.createdAt.month, t.createdAt.day);
        final key = dayKey.toIso8601String();
        final absAmount = t.amount.abs();
        final existing = dailyTotals[key];

        if (existing != null) {
          dailyTotals[key] = DailyTotal(
            date: dayKey,
            income: t.amount > 0 ? existing.income + t.amount : existing.income,
            expense: t.amount < 0 ? existing.expense + absAmount : existing.expense,
          );
        } else {
          dailyTotals[key] = DailyTotal(
            date: dayKey,
            income: t.amount > 0 ? t.amount : 0,
            expense: t.amount < 0 ? absAmount : 0,
          );
        }
      }
    }

    final sorted = dailyTotals.values.toList()..sort((a, b) => a.date.compareTo(b.date));

    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final Set<int> daysWithActivity = {};
    for (final dt in sorted) {
      if (dt.expense > 0 || dt.income > 0) {
        daysWithActivity.add(dt.date.day);
      }
    }

    int noSpendDays = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      if (d <= now.day && !daysWithActivity.contains(d)) {
        noSpendDays++;
      }
    }

    return CalendarResult(dailyTotals: sorted, noSpendDays: noSpendDays);
  }
}
