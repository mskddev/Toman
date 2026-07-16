import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../analytics/models/category_summary.dart';

class TopCategoriesCard extends StatelessWidget {
  final List<CategorySummary> currentMonthCategories;
  final Map<int, int> previousMonthTotals;
  final List<CategorySummary> allCategories;

  const TopCategoriesCard({
    super.key,
    required this.currentMonthCategories,
    required this.previousMonthTotals,
    required this.allCategories,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final formatter = NumberFormat.decimalPattern('fa');

    if (currentMonthCategories.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('بزرگترین هزینه‌ها', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
          const SizedBox(height: 16),
          ...currentMonthCategories.take(5).map((cat) {
            final prevTotal = previousMonthTotals[cat.categoryId] ?? 0;
            final change = prevTotal > 0 ? ((cat.total - prevTotal) / prevTotal * 100).round() : null;
            return _buildCategoryRow(colorScheme, formatter, cat, change);
          }),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(ColorScheme colorScheme, NumberFormat formatter, CategorySummary cat, int? changePercent) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: Color(cat.color).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Text(cat.categoryIcon, style: const TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cat.categoryName, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 14, fontWeight: FontWeight.w600, color: colorScheme.onSurface)),
                const SizedBox(height: 2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: currentMonthCategories.isNotEmpty ? cat.total / currentMonthCategories.first.total.toDouble() : 0,
                    minHeight: 4,
                    backgroundColor: colorScheme.outlineVariant.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(Color(cat.color)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatter.format(cat.total), style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 14, fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
              if (changePercent != null)
                Text(
                  '${changePercent >= 0 ? '+' : ''}$changePercent٪',
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: changePercent <= 0 ? const Color(0xFF4CAF50) : const Color(0xFFEF5350),
                  ),
                )
              else
                Text('جدید', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, color: colorScheme.onSurfaceVariant)),
            ],
          ),
        ],
      ),
    );
  }
}
