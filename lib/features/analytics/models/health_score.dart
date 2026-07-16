class HealthScore {
  final int savingRate;
  final double expenseConsistency;
  final double incomeStability;
  final int score;
  final String status;

  HealthScore({
    required this.savingRate,
    required this.expenseConsistency,
    required this.incomeStability,
    required this.score,
    required this.status,
  });

  static const int maxScore = 100;
}
