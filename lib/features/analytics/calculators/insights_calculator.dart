class InsightItem {
  final String icon; // emoji
  final String text;
  final int color;

  const InsightItem({required this.icon, required this.text, required this.color});
}

class InsightsResult {
  final int savingsAmount;
  final int savingRate;
  final int? expenseChangePercent;
  final List<InsightItem> insights;

  InsightsResult({
    required this.savingsAmount,
    required this.savingRate,
    required this.expenseChangePercent,
    required this.insights,
  });
}

class InsightsCalculator {
  InsightsResult compute({
    required int income,
    required int expense,
    required int lastMonthExpense,
    required int savingRate,
    required int noSpendDays,
  }) {
    final savingsAmount = income - expense;
    final expenseChangePercent = lastMonthExpense > 0
        ? ((expense - lastMonthExpense) / lastMonthExpense * 100).round()
        : null;

    final List<InsightItem> insights = [];

    if (savingRate >= 20) {
      insights.add(const InsightItem(
        icon: '🏆',
        text: 'نرخ پس‌انداز شما عالی است! به همین خوبی ادامه دهید.',
        color: 0xFFFF9800,
      ));
    } else if (savingRate >= 10) {
      insights.add(const InsightItem(
        icon: '👍',
        text: 'نرخ پس‌انداز خوبی دارید. سعی کنید به ۲۰٪ برسانید.',
        color: 0xFF51A2FF,
      ));
    } else {
      insights.add(const InsightItem(
        icon: '🚀',
        text: 'برای افزایش پس‌انداز، هزینه‌های غیرضروری را کاهش دهید.',
        color: 0xFFFF9800,
      ));
    }

    if (noSpendDays > 0) {
      insights.add(InsightItem(
        icon: '📅',
        text: '$noSpendDays روز بدون هزینه در این ماه داشتید.',
        color: 0xFF4CAF50,
      ));
    }

    return InsightsResult(
      savingsAmount: savingsAmount,
      savingRate: savingRate,
      expenseChangePercent: expenseChangePercent,
      insights: insights,
    );
  }
}
