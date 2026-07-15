import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class InsightsCard extends StatelessWidget {
  final int income;
  final int expense;
  final int lastMonthExpense;
  final int savingRate;
  final int noSpendDays;

  const InsightsCard({
    super.key,
    required this.income,
    required this.expense,
    required this.lastMonthExpense,
    required this.savingRate,
    required this.noSpendDays,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat.decimalPattern('fa');

    final expenseChange = lastMonthExpense > 0 ? ((expense - lastMonthExpense) / lastMonthExpense * 100).round() : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF51A2FF).withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF51A2FF).withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline, size: 18, color: const Color(0xFF51A2FF)),
              const SizedBox(width: 6),
              Text('بینش مالی', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
            ],
          ),
          const SizedBox(height: 14),
          _buildInsight(context, Icons.savings_outlined, const Color(0xFF4CAF50),
            'شما ${formatter.format(income - expense)} تومان این ماه پس‌انداز کردید که $savingRate٪ درآمدتان است.'),
          const SizedBox(height: 10),
          if (expenseChange != null)
            _buildInsight(context,
              expenseChange <= 0 ? Icons.trending_down : Icons.trending_up,
              expenseChange <= 0 ? const Color(0xFF4CAF50) : const Color(0xFFEF5350),
              expenseChange <= 0
                ? 'هزینه‌ها نسبت به ماه قبل $expenseChange٪ کاهش داشته است. عالی!'
                : 'هزینه‌ها نسبت به ماه قبل $expenseChange٪ افزایش داشته است. مراقب باشید!'
            ),
          if (expenseChange != null) const SizedBox(height: 10),
          if (savingRate >= 20)
            _buildInsight(context, Icons.emoji_events_outlined, const Color(0xFFFF9800),
              'نرخ پس‌انداز شما عالی است! به همین خوبی ادامه دهید.')
          else if (savingRate >= 10)
            _buildInsight(context, Icons.thumb_up_outlined, const Color(0xFF51A2FF),
              'نرخ پس‌انداز خوبی دارید. سعی کنید به ۲۰٪ برسانید.')
          else
            _buildInsight(context, Icons.rocket_launch_outlined, const Color(0xFFFF9800),
              'برای افزایش پس‌انداز، هزینه‌های غیرضروری را کاهش دهید.'),
          if (noSpendDays > 0) ...[
            const SizedBox(height: 10),
            _buildInsight(context, Icons.event_available_outlined, const Color(0xFF4CAF50),
              '$noSpendDays روز بدون هزینه در این ماه داشتید.'),
          ],
        ],
      ),
    );
  }

  Widget _buildInsight(BuildContext context, IconData icon, Color color, String text) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 1),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: colorScheme.onSurface, height: 1.5)),
        ),
      ],
    );
  }
}
