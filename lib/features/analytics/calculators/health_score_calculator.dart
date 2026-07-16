import '../../../database/app_database.dart';
import '../models/health_score.dart';

class HealthScoreCalculator {
  HealthScore compute(List<Transaction> transactions, DateTime now) {
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final thisMonthEnd = DateTime(now.year, now.month + 1, 1);

    int currentMonthIncome = 0;
    int currentMonthExpense = 0;
    final List<double> monthlyExpenses = [];
    final List<double> monthlyIncomes = [];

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

      if (amount < 0) {
        monthlyExpenses.add(absAmount.toDouble());
      } else if (amount > 0) {
        monthlyIncomes.add(amount.toDouble());
      }
    }

    final savingRate = currentMonthIncome > 0
        ? ((currentMonthIncome - currentMonthExpense) / currentMonthIncome * 100).round()
        : 0;

    final expenseConsistency = monthlyExpenses.length > 1
        ? _coefficientOfVariation(monthlyExpenses)
        : 1.0;

    final incomeStability = monthlyIncomes.length > 1
        ? _coefficientOfVariation(monthlyIncomes)
        : 1.0;

    final score = _computeScore(savingRate, expenseConsistency, incomeStability);
    final status = score >= 70 ? 'خوب' : score >= 40 ? 'نیاز به بهبود' : 'ضعیف';

    return HealthScore(
      savingRate: savingRate,
      expenseConsistency: expenseConsistency,
      incomeStability: incomeStability,
      score: score,
      status: status,
    );
  }

  int _computeScore(int savingRate, double expenseConsistency, double incomeStability) {
    int score = 0;

    if (savingRate >= 20) {
      score += 35;
    } else if (savingRate >= 10) {
      score += 25;
    } else if (savingRate >= 5) {
      score += 15;
    }

    if (expenseConsistency < 0.2) {
      score += 30;
    } else if (expenseConsistency < 0.4) {
      score += 20;
    } else {
      score += 10;
    }

    if (incomeStability < 0.2) {
      score += 35;
    } else if (incomeStability < 0.4) {
      score += 25;
    } else {
      score += 15;
    }

    return score;
  }

  double _coefficientOfVariation(List<double> values) {
    if (values.isEmpty) return 1.0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    if (mean == 0) return 1.0;
    final variance = values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / values.length;
    return variance / mean;
  }
}
