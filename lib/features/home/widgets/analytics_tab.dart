import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../../banks/services/bank_connection_repository.dart';
import '../../analytics/analytics_service.dart';
import '../../analytics/models/analytics_result.dart';
import 'analytics/widgets/money_calendar.dart';

class AnalyticsTab extends StatefulWidget {
  final TransactionRepository transactionRepository;
  final BankConnectionRepository bankConnectionRepository;

  const AnalyticsTab({
    super.key,
    required this.transactionRepository,
    required this.bankConnectionRepository,
  });

  @override
  State<AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<AnalyticsTab> {
  final _analyticsService = AnalyticsService();
  StreamSubscription<List<Transaction>>? _subscription;
  AnalyticsResult? _cachedResult;
  int? _selectedYear;
  int? _selectedMonth;

  String _toPersianDigits(String input) {
    const en = '0123456789';
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    return input.replaceAllMapped(
      RegExp(r'[0-9]'),
      (m) => fa[en.indexOf(m.group(0)!)],
    );
  }

  @override
  void initState() {
    super.initState();
    final threeMonthsAgo = DateTime(DateTime.now().year, DateTime.now().month - 3, 1);
    _subscription = widget
        .transactionRepository
        .watchTransactionsSince(threeMonthsAgo)
        .listen((transactions) {
      if (!mounted) return;
      final now = DateTime.now();
      _cachedResult = _analyticsService.computeAnalytics(transactions, now);
      if (_selectedYear == null || _selectedMonth == null) {
        final jNow = Jalali.fromDateTime(now);
        _selectedYear = jNow.year;
        _selectedMonth = jNow.month;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _cachedResult == null
              ? const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                )
              : _buildContent(colorScheme, _cachedResult!),
        ),
      ),
    );
  }

  Widget _buildContent(ColorScheme colorScheme, AnalyticsResult computations) {
    final List<Jalali> availableMonths = [];
    final jNow = Jalali.now();
    for (int i = 0; i < 3; i++) {
      int y = jNow.year;
      int m = jNow.month - i;
      if (m <= 0) {
        m += 12;
        y -= 1;
      }
      availableMonths.add(Jalali(y, m, 1));
    }

    final selectedJalali = Jalali(_selectedYear ?? jNow.year, _selectedMonth ?? jNow.month, 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          textDirection: TextDirection.rtl,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'آمار و تحلیل',
              style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 22, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Jalali>(
                  value: availableMonths.any((j) => j.year == selectedJalali.year && j.month == selectedJalali.month) 
                      ? availableMonths.firstWhere((j) => j.year == selectedJalali.year && j.month == selectedJalali.month)
                      : availableMonths.first,
                  icon: Icon(Icons.keyboard_arrow_down_rounded, color: colorScheme.onSurface),
                  style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 14, fontWeight: FontWeight.w600, color: colorScheme.onSurface),
                  dropdownColor: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  onChanged: (Jalali? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedYear = newValue.year;
                        _selectedMonth = newValue.month;
                      });
                    }
                  },
                  items: availableMonths.map<DropdownMenuItem<Jalali>>((Jalali j) {
                    final monthName = j.formatter.mN;
                    final yearString = _toPersianDigits(j.year.toString());
                    return DropdownMenuItem<Jalali>(
                      value: j,
                      child: Text('$monthName $yearString'),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        MoneyCalendar(
          dailyTotals: computations.dailyTotals,
          year: _selectedYear ?? jNow.year,
          month: _selectedMonth ?? jNow.month,
        ),
        const SizedBox(height: 120),
      ],
    );
  }
}
