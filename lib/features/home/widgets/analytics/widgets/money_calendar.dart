import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:flow/core/utils/jalali_utils.dart';
import '../../../../analytics/models/trend_data.dart';

class MoneyCalendar extends StatefulWidget {
  final List<DailyTotal> dailyTotals;
  final int year; // Jalali year
  final int month; // Jalali month

  const MoneyCalendar({
    super.key,
    required this.dailyTotals,
    required this.year,
    required this.month,
  });

  @override
  State<MoneyCalendar> createState() => _MoneyCalendarState();
}

class _MoneyCalendarState extends State<MoneyCalendar> {
  OverlayEntry? _tooltipEntry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _removeTooltip();
  }

  @override
  void dispose() {
    _removeTooltip();
    super.dispose();
  }

  void _removeTooltip() {
    _tooltipEntry?.remove();
    _tooltipEntry = null;
  }

  String _toPersianDigits(String input) {
    const en = '0123456789';
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    return input.replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => fa[en.indexOf(m.group(0)!)],
    );
  }

  void _showTooltip(BuildContext context, TapUpDetails details, DailyTotal? dt, int day) {
    _removeTooltip();

    final position = details.globalPosition;
    
    final jDate = Jalali(widget.year, widget.month, day);
    final String dayFormatted = _toPersianDigits(day.toString());
    final String title = '$dayFormatted ${jDate.formatter.mN}';
    
    final String incomeStr = dt != null 
        ? _toPersianDigits(dt.income.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')) 
        : '۰';
    final String expenseStr = dt != null 
        ? _toPersianDigits(dt.expense.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')) 
        : '۰';

    _tooltipEntry = OverlayEntry(
      builder: (context) => TapRegion(
        onTapOutside: (_) => _removeTooltip(),
        child: Stack(
          children: [
            Positioned(
              left: position.dx - 60, // Try to center based on width of 120
              top: position.dy - 90, // Positioned above the day
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 120,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: const TextStyle(fontFamily: 'PeydaFaNum', color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('درآمد: $incomeStr', style: const TextStyle(fontFamily: 'PeydaFaNum', color: Colors.greenAccent, fontSize: 10)),
                      Text('هزینه: $expenseStr', style: const TextStyle(fontFamily: 'PeydaFaNum', color: Colors.redAccent, fontSize: 10)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    Overlay.of(context).insert(_tooltipEntry!);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    
    // Jalali-based calendar logic
    final daysInMonth = jalaliMonthDays(widget.year, widget.month);
    final firstDayOfWeek = Jalali(widget.year, widget.month, 1).toDateTime().weekday; // 1=Mon ... 7=Sun
    final monthName = formatJalaliMonthName(Jalali(widget.year, widget.month, 1).toDateTime());
    
    final jNow = Jalali.now();
    final isCurrentMonth = jNow.year == widget.year && jNow.month == widget.month;

    final dayTotals = <int, DailyTotal>{};
    for (final dt in widget.dailyTotals) {
      final jDate = dt.jalaliDate;
      if (jDate.year == widget.year && jDate.month == widget.month) {
        dayTotals[jDate.day] = dt;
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
          ..._buildWeeks(context, daysInMonth, firstDayOfWeek, dayTotals, isCurrentMonth, jNow.day, colorScheme),
        ],
      ),
    );
  }

  List<Widget> _buildWeeks(BuildContext context, int daysInMonth, int firstDayOfWeek, Map<int, DailyTotal> dayTotals, bool isCurrentMonth, int today, ColorScheme colorScheme) {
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
          final isFuture = isCurrentMonth && day > today;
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

          final int currentDay = day; // Capture for closure
          final Widget child = Container(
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
          );

          cells.add(
            isFuture
                ? child
                : GestureDetector(
                    onTapUp: (details) => _showTooltip(context, details, dt, currentDay),
                    child: child,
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
