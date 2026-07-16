import '../../../database/app_database.dart';
import '../models/category_summary.dart';

class CategoryCalculator {
  List<CategorySummary> computeCurrentMonthCategories(
    List<Transaction> transactions,
    DateTime now,
  ) {
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final thisMonthEnd = DateTime(now.year, now.month + 1, 1);

    final Map<int, int> totals = {};
    final Map<int, int> counts = {};

    for (final t in transactions) {
      if (!t.createdAt.isBefore(thisMonthStart) &&
          t.createdAt.isBefore(thisMonthEnd) &&
          t.amount < 0 &&
          t.categoryId != null) {
        totals[t.categoryId!] = (totals[t.categoryId!] ?? 0) + t.amount.abs();
        counts[t.categoryId!] = (counts[t.categoryId!] ?? 0) + 1;
      }
    }

    return totals.entries
        .map((e) => CategorySummary(
              categoryId: e.key,
              categoryName: '',
              categoryIcon: '',
              color: 0xFF9E9E9E,
              total: e.value,
              count: counts[e.key] ?? 0,
            ))
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));
  }

  Map<int, int> computePreviousMonthCategoryTotals(
    List<Transaction> transactions,
    DateTime now,
  ) {
    final lastMonthStart = DateTime(now.year, now.month - 1, 1);
    final thisMonthStart = DateTime(now.year, now.month, 1);

    final Map<int, int> totals = {};

    for (final t in transactions) {
      if (!t.createdAt.isBefore(lastMonthStart) &&
          t.createdAt.isBefore(thisMonthStart) &&
          t.amount < 0 &&
          t.categoryId != null) {
        totals[t.categoryId!] = (totals[t.categoryId!] ?? 0) + t.amount.abs();
      }
    }

    return totals;
  }
}
