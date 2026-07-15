import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class IncomeExpenseCard extends StatelessWidget {
  final int income;
  final int expense;
  final String monthLabel;

  const IncomeExpenseCard({
    super.key,
    required this.income,
    required this.expense,
    required this.monthLabel,
  });

  int get saved => income - expense;
  int get savingRate => income > 0 ? ((saved / income) * 100).round() : 0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final formatter = NumberFormat.decimalPattern('fa');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [Colors.white.withValues(alpha: 0.06), Colors.white.withValues(alpha: 0.02)]
              : [const Color(0xFF51A2FF).withValues(alpha: 0.06), Colors.black.withValues(alpha: 0.02)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF51A2FF).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(monthLabel, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF51A2FF))),
              ),
              const Spacer(),
              if (savingRate >= 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('$savingRate٪ پس‌انداز', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF4CAF50))),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.arrow_downward, size: 14, color: const Color(0xFF4CAF50)),
                        const SizedBox(width: 4),
                        Text('درآمد', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: colorScheme.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(formatter.format(income), style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF4CAF50))),
                    Text('تومان', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, color: colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.arrow_upward, size: 14, color: const Color(0xFFEF5350)),
                        const SizedBox(width: 4),
                        Text('هزینه', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: colorScheme.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(formatter.format(expense), style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFFEF5350))),
                    Text('تومان', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, color: colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.savings_outlined, size: 18, color: saved >= 0 ? const Color(0xFF4CAF50) : const Color(0xFFEF5350)),
                const SizedBox(width: 8),
                Text('پس‌انداز شده: ', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 14, color: colorScheme.onSurfaceVariant)),
                Text(formatter.format(saved.abs()), style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 14, fontWeight: FontWeight.bold, color: saved >= 0 ? const Color(0xFF4CAF50) : const Color(0xFFEF5350))),
                const SizedBox(width: 4),
                Text('تومان', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, color: colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
