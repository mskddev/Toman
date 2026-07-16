import '../../database/app_database.dart';
import 'calculators/calendar_calculator.dart';
import 'calculators/category_calculator.dart';
import 'calculators/health_score_calculator.dart';
import 'calculators/spending_trend_calculator.dart';
import 'models/analytics_result.dart';

class AnalyticsService {
  final _healthScoreCalculator = HealthScoreCalculator();
  final _spendingTrendCalculator = SpendingTrendCalculator();
  final _categoryCalculator = CategoryCalculator();
  final _calendarCalculator = CalendarCalculator();

  AnalyticsResult computeAnalytics(List<Transaction> transactions, DateTime now) {
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final thisMonthEnd = DateTime(now.year, now.month + 1, 1);
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);

    int currentMonthIncome = 0;
    int currentMonthExpense = 0;
    int lastMonthExpense = 0;

    for (final t in transactions) {
      final amount = t.amount;
      final absAmount = amount.abs();

      if (!t.createdAt.isBefore(thisMonthStart) && t.createdAt.isBefore(thisMonthEnd)) {
        if (amount > 0) {
          currentMonthIncome += amount;
        } else {
          currentMonthExpense += absAmount;
        }
      }

      if (!t.createdAt.isBefore(lastMonthStart) && t.createdAt.isBefore(thisMonthStart)) {
        if (amount < 0) {
          lastMonthExpense += absAmount;
        }
      }
    }

    final healthScore = _healthScoreCalculator.compute(transactions, now);
    final weekData = _spendingTrendCalculator.computeWeekData(transactions, now);
    final monthData = _spendingTrendCalculator.computeMonthData(transactions, now);
    final yearData = _spendingTrendCalculator.computeYearData(transactions, now);
    final currentMonthCategories = _categoryCalculator.computeCurrentMonthCategories(transactions, now);
    final previousMonthCategoryTotals = _categoryCalculator.computePreviousMonthCategoryTotals(transactions, now);
    final calendarResult = _calendarCalculator.compute(transactions, now);

    return AnalyticsResult(
      currentMonthIncome: currentMonthIncome,
      currentMonthExpense: currentMonthExpense,
      lastMonthExpense: lastMonthExpense,
      savingRate: healthScore.savingRate,
      expenseConsistency: healthScore.expenseConsistency,
      incomeStability: healthScore.incomeStability,
      currentMonthCategories: currentMonthCategories,
      previousMonthCategoryTotals: previousMonthCategoryTotals,
      allCategories: currentMonthCategories,
      weekData: weekData,
      monthData: monthData,
      yearData: yearData,
      dailyTotals: calendarResult.dailyTotals,
      noSpendDays: calendarResult.noSpendDays,
      healthScore: healthScore,
    );
  }
}
