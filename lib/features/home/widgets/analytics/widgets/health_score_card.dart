import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HealthScoreCard extends StatelessWidget {
  final int savingRate;
  final double expenseConsistency;
  final double incomeStability;
  final bool hasEmergencyFund;

  const HealthScoreCard({
    super.key,
    required this.savingRate,
    required this.expenseConsistency,
    required this.incomeStability,
    required this.hasEmergencyFund,
  });

  int get _score {
    int score = 0;
    if (savingRate >= 20) { score += 30; }
    else if (savingRate >= 10) { score += 20; }
    else if (savingRate >= 5) { score += 10; }
    if (expenseConsistency < 0.2) { score += 25; }
    else if (expenseConsistency < 0.4) { score += 15; }
    else { score += 5; }
    if (incomeStability < 0.2) { score += 20; }
    else if (incomeStability < 0.4) { score += 10; }
    else { score += 5; }
    if (hasEmergencyFund) { score += 25; }
    return score;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final formatter = NumberFormat.decimalPattern('fa');
    final score = _score;
    final status = score >= 70 ? 'خوب' : score >= 40 ? 'نیاز به بهبود' : 'ضعیف';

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
          Row(
            children: [
              Text('سلامت مالی', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: score >= 70 ? const Color(0xFF4CAF50).withValues(alpha: 0.15) : score >= 40 ? const Color(0xFFFF9800).withValues(alpha: 0.15) : const Color(0xFFEF5350).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(status, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, color: score >= 70 ? const Color(0xFF4CAF50) : score >= 40 ? const Color(0xFFFF9800) : const Color(0xFFEF5350))),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatter.format(score), style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 42, fontWeight: FontWeight.bold, color: colorScheme.onSurface, height: 1)),
              Padding(
                padding: const EdgeInsets.only(bottom: 6, right: 4),
                child: Text('/100', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 16, color: colorScheme.onSurfaceVariant)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildMetric(colorScheme, 'نرخ پس‌انداز', '$savingRate٪', score >= 10, savingRate >= 5),
          const SizedBox(height: 8),
          _buildMetric(colorScheme, 'ثبات هزینه‌ها', expenseConsistency < 0.2 ? 'پایدار' : expenseConsistency < 0.4 ? 'متوسط' : 'متغیر', expenseConsistency < 0.4, true),
          const SizedBox(height: 8),
          _buildMetric(colorScheme, 'ثبات درآمد', incomeStability < 0.2 ? 'پایدار' : incomeStability < 0.4 ? 'متوسط' : 'متغیر', incomeStability < 0.4, true),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          if (savingRate >= 10)
            _buildIndicator('✓', 'پس‌انداز منظم', const Color(0xFF4CAF50))
          else
            _buildIndicator('⚠', 'پس‌انداز کم', const Color(0xFFFF9800)),
          const SizedBox(height: 6),
          if (expenseConsistency < 0.3)
            _buildIndicator('✓', 'کاهش هزینه‌ها', const Color(0xFF4CAF50))
          else
            _buildIndicator('⚠', 'نوسان هزینه‌ها', const Color(0xFFFF9800)),
          const SizedBox(height: 6),
          if (!hasEmergencyFund)
            _buildIndicator('⚠', 'صندوق اضطراری ندارید', const Color(0xFFFF9800))
          else
            _buildIndicator('✓', 'صندوق اضطراری دارید', const Color(0xFF4CAF50)),
        ],
      ),
    );
  }

  Widget _buildMetric(ColorScheme colorScheme, String label, String value, bool positive, bool neutral) {
    return Row(
      children: [
        Icon(positive ? Icons.check_circle : neutral ? Icons.info_outline : Icons.warning_amber_outlined, size: 14, color: positive ? const Color(0xFF4CAF50) : neutral ? const Color(0xFFFF9800) : const Color(0xFFEF5350)),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: colorScheme.onSurfaceVariant)),
        const Spacer(),
        Text(value, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, fontWeight: FontWeight.w600, color: positive ? const Color(0xFF4CAF50) : neutral ? const Color(0xFFFF9800) : const Color(0xFFEF5350))),
      ],
    );
  }

  Widget _buildIndicator(String icon, String text, Color color) {
    return Row(
      children: [
        Text(icon, style: TextStyle(fontSize: 14)),
        const SizedBox(width: 8),
        Text(text, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: color, fontWeight: FontWeight.w500)),
      ],
    );
  }
}
