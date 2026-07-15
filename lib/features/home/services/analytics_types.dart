class CategorySummary {
  final int categoryId;
  final String categoryName;
  final String categoryIcon;
  final int color;
  final int total;
  final int count;

  CategorySummary({
    required this.categoryId,
    required this.categoryName,
    required this.categoryIcon,
    required this.color,
    required this.total,
    required this.count,
  });
}

class ChartDataPoint {
  final String label;
  final int value;

  ChartDataPoint({required this.label, required this.value});
}

class DailyTotal {
  final DateTime date;
  final int income;
  final int expense;

  DailyTotal({
    required this.date,
    required this.income,
    required this.expense,
  });
}
