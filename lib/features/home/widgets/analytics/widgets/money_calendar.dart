import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../analytics/models/trend_data.dart';

class MoneyCalendar extends StatelessWidget {
  final List<DailyTotal> dailyTotals;
  final int year;
  final int month;

  const MoneyCalendar({
    super.key,
    required this.dailyTotals,
    required this.year,
    required this.month,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final now = DateTime.now();
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final firstDayOfWeek = DateTime(year, month, 1).weekday; // 1=Mon ... 7=Sun
    final monthName = DateFormat('MMMM', 'fa').format(DateTime(year, month));

    final dayTotals = <int, DailyTotal>{};
    for (final dt in dailyTotals) {
      if (dt.date.year == year && dt.date.month == month) {
        dayTotals[dt.date.day] = dt;
      }
    }

    final weekDayHeaders = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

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
              Text('تقویم جریان نقدی', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
              const Spacer(),
              Text(monthName, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: colorScheme.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _buildLegendDot(context, const Color(0xFF4CAF50), 'درآمد'),
              const SizedBox(width: 12),
              _buildLegendDot(context, const Color(0xFFEF5350), 'هزینه'),
              const SizedBox(width: 12),
              _buildLegendDot(context, colorScheme.outlineVariant.withValues(alpha: 0.4), 'بدون تراکنش'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekDayHeaders.map((d) => SizedBox(
              width: 28,
              child: Text(d, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, fontWeight: FontWeight.w600, color: colorScheme.onSurfaceVariant)),
            )).toList(),
          ),
          const SizedBox(height: 6),
          ..._buildWeeks(context, daysInMonth, firstDayOfWeek, dayTotals, now, colorScheme),
        ],
      ),
    );
  }

  List<Widget> _buildWeeks(BuildContext context, int daysInMonth, int firstDayOfWeek, Map<int, DailyTotal> dayTotals, DateTime now, ColorScheme colorScheme) {
    final weeks = <Widget>[];
    int day = 1;
    int weekday = firstDayOfWeek;

    while (day <= daysInMonth) {
      final cells = <Widget>[];
      for (int i = 1; i <= 7; i++) {
        if ((i < weekday || day > daysInMonth) && weeks.isNotEmpty) {
          cells.add(const SizedBox(width: 28, height: 28));
        } else if (day <= daysInMonth) {
          final dt = dayTotals[day];
          final isFuture = DateTime(year, month, day).isAfter(now);
          Color cellColor;
          if (isFuture) {
            cellColor = Colors.transparent;
          } else if (dt == null) {
            cellColor = colorScheme.outlineVariant.withValues(alpha: 0.15);
          } else if (dt.income > 0 && dt.expense == 0) {
            cellColor = const Color(0xFF4CAF50);
          } else if (dt.expense > 0 && dt.income == 0) {
            cellColor = const Color(0xFFEF5350);
          } else if (dt.income > 0 && dt.expense > 0) {
            cellColor = dt.income >= dt.expense ? const Color(0xFF66BB6A) : const Color(0xFFE57373);
          } else {
            cellColor = colorScheme.outlineVariant.withValues(alpha: 0.15);
          }

          cells.add(
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                color: cellColor.withValues(alpha: isFuture ? 0.1 : 0.85),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isFuture ? colorScheme.onSurfaceVariant.withValues(alpha: 0.3) :
                           dt != null ? Colors.white : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
          day++;
        } else {
          cells.add(const SizedBox(width: 28, height: 28));
        }
      }
      weeks.add(Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: cells,
        ),
      ));
      weekday = 1;
    }
    return weeks;
  }

  Widget _buildLegendDot(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}
