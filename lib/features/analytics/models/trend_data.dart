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
