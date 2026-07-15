import 'analytics_types.dart';

class AnalyticsResult {
  final int currentMonthIncome;
  final int currentMonthExpense;
  final int lastMonthExpense;
  final int savingRate;
  final double expenseConsistency;
  final double incomeStability;
  final bool hasEmergencyFund;
  final List<CategorySummary> currentMonthCategories;
  final Map<int, int> previousMonthCategoryTotals;
  final List<CategorySummary> allCategories;
  final List<ChartDataPoint> weekData;
  final List<ChartDataPoint> monthData;
  final List<ChartDataPoint> yearData;
  final List<DailyTotal> dailyTotals;
  final int noSpendDays;

  AnalyticsResult({
    required this.currentMonthIncome,
    required this.currentMonthExpense,
    required this.lastMonthExpense,
    required this.savingRate,
    required this.expenseConsistency,
    required this.incomeStability,
    required this.hasEmergencyFund,
    required this.currentMonthCategories,
    required this.previousMonthCategoryTotals,
    required this.allCategories,
    required this.weekData,
    required this.monthData,
    required this.yearData,
    required this.dailyTotals,
    required this.noSpendDays,
  });
}


