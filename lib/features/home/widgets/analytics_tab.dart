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
  int _cachedYear = 0;
  int _cachedMonth = 0;

  @override
  void initState() {
    super.initState();
    final sixMonthsAgo = DateTime(DateTime.now().year, DateTime.now().month - 6, 1);
    _subscription = widget
        .transactionRepository
        .watchTransactionsSince(sixMonthsAgo)
        .listen((transactions) {
      if (!mounted) return;
      final now = DateTime.now();
      _cachedResult = _analyticsService.computeAnalytics(transactions, now);
      final jNow = Jalali.fromDateTime(now);
      _cachedYear = jNow.year;
      _cachedMonth = jNow.month;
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
    final jNow = Jalali.now();

    if (_cachedResult != null && (_cachedYear != jNow.year || _cachedMonth != jNow.month)) {
      _cachedYear = jNow.year;
      _cachedMonth = jNow.month;
    }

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            'آمار و تحلیل',
            style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 22, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
          ),
        ),
        const SizedBox(height: 24),
        MoneyCalendar(
          dailyTotals: computations.dailyTotals,
          year: _cachedYear,
          month: _cachedMonth,
        ),
        const SizedBox(height: 120),
      ],
    );
  }
}
