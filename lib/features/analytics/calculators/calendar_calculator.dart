import 'package:shamsi_date/shamsi_date.dart';
import '../../../database/app_database.dart';
import '../models/trend_data.dart';

class CalendarResult {
  final List<DailyTotal> dailyTotals;
  final int noSpendDays;

  CalendarResult({required this.dailyTotals, required this.noSpendDays});
}

class CalendarCalculator {
  CalendarResult compute(List<Transaction> transactions, DateTime now) {
    final jNow = Jalali.fromDateTime(now);

    final Map<String, DailyTotal> dailyTotals = {};

    for (final t in transactions) {
      if (t.direction == 'transfer') continue;

      final jT = Jalali.fromDateTime(t.createdAt);
      final dayKey = Jalali(jT.year, jT.month, jT.day).toDateTime();
      final key = dayKey.toIso8601String();
      final absAmount = t.amount.abs();
      final existing = dailyTotals[key];

      final bool isIncome = t.direction == 'income' || (t.direction == null && t.amount > 0);
      final bool isExpense = t.direction == 'expense' || (t.direction == null && t.amount < 0);

      if (existing != null) {
        dailyTotals[key] = DailyTotal(
          date: dayKey,
          income: isIncome ? existing.income + absAmount : existing.income,
          expense: isExpense ? existing.expense + absAmount : existing.expense,
        );
      } else {
        dailyTotals[key] = DailyTotal(
          date: dayKey,
          income: isIncome ? absAmount : 0,
          expense: isExpense ? absAmount : 0,
        );
      }
    }

    final sorted = dailyTotals.values.toList()..sort((a, b) => a.date.compareTo(b.date));

    // Calculate days in the current Jalali month
    final daysInMonth = _getDaysInJalaliMonth(jNow.year, jNow.month);
    final Set<int> daysWithActivity = {};
    for (final dt in sorted) {
      // Use the cached jalaliDate for efficiency
      if (dt.expense > 0 || dt.income > 0) {
        daysWithActivity.add(dt.jalaliDate.day);
      }
    }

    int noSpendDays = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      if (d <= jNow.day && !daysWithActivity.contains(d)) {
        noSpendDays++;
      }
    }

    return CalendarResult(dailyTotals: sorted, noSpendDays: noSpendDays);
  }

  int _getDaysInJalaliMonth(int year, int month) {
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    return Jalali(year + 1, 1, 1).toDateTime().difference(Jalali(year, 12, 1).toDateTime()).inDays;
  }
}
