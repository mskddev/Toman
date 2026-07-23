import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:toman/core/utils/jalali_utils.dart';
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
  int? _selectedDay;

  String _toPersianDigits(String input) {
    const en = '0123456789';
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    return input.replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => fa[en.indexOf(m.group(0)!)],
    );
  }

  String _formatAmount(int amount) {
    if (amount == 0) return '۰ تومان';
    final formatted = amount.abs().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '${_toPersianDigits(formatted)} تومان';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    
    // Jalali-based calendar logic
    final daysInMonth = jalaliMonthDays(widget.year, widget.month);
    // Convert DateTime.weekday (Mon=1...Sun=7) to Jalali week offset (Sat=0...Fri=6)
    final firstDayOffset = (Jalali(widget.year, widget.month, 1).toDateTime().weekday + 1) % 7;
    final monthName = formatJalaliMonthName(Jalali(widget.year, widget.month, 1).toDateTime());
    
    final jNow = Jalali.now();
    final isCurrentMonth = jNow.year == widget.year && jNow.month == widget.month;

    final dayTotals = <int, DailyTotal>{};
    int totalExpenseInMonth = 0;
    for (final dt in widget.dailyTotals) {
      final jDate = dt.jalaliDate;
      if (jDate.year == widget.year && jDate.month == widget.month) {
        dayTotals[jDate.day] = dt;
        totalExpenseInMonth += dt.expense;
      }
    }

    final elapsedDays = isCurrentMonth ? jNow.day.clamp(1, daysInMonth) : daysInMonth;
    final averageDailySpend = elapsedDays > 0 ? (totalExpenseInMonth ~/ elapsedDays) : 0;

    final weekDayHeaders = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    final selectedDt = _selectedDay != null ? dayTotals[_selectedDay] : null;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تقویم جریان نقدی',
                style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$monthName ${_toPersianDigits(widget.year.toString())}',
                    style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'میانگین خرج روزانه: ${_formatAmount(averageDailySpend)}',
                    style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Legend Row
          Row(
            children: [
              _buildLegendDot(context, const Color(0xFF4CAF50), 'واریز'),
              const SizedBox(width: 12),
              _buildLegendDot(context, const Color(0xFFEF5350), 'برداشت'),
              const SizedBox(width: 12),
              _buildLegendDot(context, colorScheme.outlineVariant.withValues(alpha: 0.4), 'بدون تراکنش'),
            ],
          ),
          const SizedBox(height: 16),

          // Weekday Headers
          Row(
            textDirection: TextDirection.rtl,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekDayHeaders.map((d) => SizedBox(
              width: 28,
              child: Text(d, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 11, fontWeight: FontWeight.w600, color: colorScheme.onSurfaceVariant)),
            )).toList(),
          ),
          const SizedBox(height: 6),

          // Calendar Grid Weeks
          ..._buildWeeks(context, daysInMonth, firstDayOffset, dayTotals, isCurrentMonth, jNow.day, colorScheme),

          // Selected Day Inspector Panel
          if (_selectedDay != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 14, color: colorScheme.onSurface),
                      const SizedBox(width: 6),
                      Text(
                        '${_toPersianDigits(_selectedDay.toString())} $monthName',
                        style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => setState(() => _selectedDay = null),
                        child: Icon(Icons.close, size: 16, color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4CAF50).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.arrow_downward_rounded, size: 14, color: Color(0xFF4CAF50)),
                                  const SizedBox(width: 4),
                                  Text(
                                    'واریز',
                                    style: const TextStyle(
                                      fontFamily: 'PeydaFaNum',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _formatAmount(selectedDt?.income ?? 0),
                                style: const TextStyle(
                                  fontFamily: 'PeydaFaNum',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2E7D32),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF5350).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.arrow_upward_rounded, size: 14, color: Color(0xFFEF5350)),
                                  const SizedBox(width: 4),
                                  Text(
                                    'برداشت',
                                    style: const TextStyle(
                                      fontFamily: 'PeydaFaNum',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFC62828),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _formatAmount(selectedDt?.expense ?? 0),
                                style: const TextStyle(
                                  fontFamily: 'PeydaFaNum',
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFC62828),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildWeeks(BuildContext context, int daysInMonth, int firstDayOffset, Map<int, DailyTotal> dayTotals, bool isCurrentMonth, int today, ColorScheme colorScheme) {
    final weeks = <Widget>[];
    int day = 1;

    while (day <= daysInMonth) {
      final cells = <Widget>[];
      for (int i = 0; i < 7; i++) {
        if (day == 1 && i < firstDayOffset) {
          cells.add(const SizedBox(width: 28, height: 28));
        } else if (day <= daysInMonth) {
          final dt = dayTotals[day];
          final isFuture = isCurrentMonth && day > today;
          final isSelected = _selectedDay == day;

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
          final Widget child = AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: cellColor.withValues(alpha: isFuture ? 0.1 : 0.85),
              borderRadius: BorderRadius.circular(6),
              border: isSelected
                  ? Border.all(color: colorScheme.primary, width: 2)
                  : null,
            ),
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  fontFamily: 'PeydaFaNum',
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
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
                    onTap: () {
                      setState(() {
                        _selectedDay = (_selectedDay == currentDay) ? null : currentDay;
                      });
                    },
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
          textDirection: TextDirection.rtl,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: cells,
        ),
      ));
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
