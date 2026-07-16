import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../../banks/services/bank_connection_repository.dart';
import '../../analytics/analytics_service.dart';
import '../../analytics/models/analytics_result.dart';
import 'analytics/widgets/health_score_card.dart';
import 'analytics/widgets/income_expense_card.dart';
import 'analytics/widgets/spending_trend_chart.dart';
import 'analytics/widgets/top_categories_card.dart';
import 'analytics/widgets/money_calendar.dart';
import 'analytics/widgets/insights_card.dart';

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
  List<Transaction> _lastTransactions = [];
  String? _monthName;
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
      _lastTransactions = transactions;
      _cachedYear = now.year;
      _cachedMonth = now.month;
      _monthName ??= DateFormat('MMMM', 'fa').format(now);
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
    final now = DateTime.now();

    if (_cachedResult != null && (_cachedYear != now.year || _cachedMonth != now.month)) {
      final newResult = _analyticsService.computeAnalytics(_lastTransactions, now);
      _cachedResult = newResult;
      _cachedYear = now.year;
      _cachedMonth = now.month;
      _monthName ??= DateFormat('MMMM', 'fa').format(now);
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
              : _buildContent(colorScheme, _cachedResult!, _lastTransactions.isEmpty),
        ),
      ),
    );
  }

  Widget _buildContent(ColorScheme colorScheme, AnalyticsResult computations, bool empty) {
    if (empty) {
      return _buildEmptyState(colorScheme);
    }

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
        HealthScoreCard(
          savingRate: computations.savingRate,
          expenseConsistency: computations.expenseConsistency,
          incomeStability: computations.incomeStability,
          score: computations.healthScore.score,
          status: computations.healthScore.status,
        ),
        const SizedBox(height: 16),
        IncomeExpenseCard(
          income: computations.currentMonthIncome,
          expense: computations.currentMonthExpense,
          monthLabel: _monthName ?? '',
        ),
        const SizedBox(height: 16),
        SpendingTrendChart(
          weekData: computations.weekData,
          monthData: computations.monthData,
          yearData: computations.yearData,
        ),
        const SizedBox(height: 16),
        TopCategoriesCard(
          currentMonthCategories: computations.currentMonthCategories,
          previousMonthTotals: computations.previousMonthCategoryTotals,
          allCategories: computations.allCategories,
        ),
        const SizedBox(height: 16),
        MoneyCalendar(
          dailyTotals: computations.dailyTotals,
          year: DateTime.now().year,
          month: DateTime.now().month,
        ),
        const SizedBox(height: 16),
        InsightsCard(
          income: computations.currentMonthIncome,
          expense: computations.currentMonthExpense,
          lastMonthExpense: computations.lastMonthExpense,
          savingRate: computations.savingRate,
          noSpendDays: computations.noSpendDays,
        ),
        const SizedBox(height: 120),
      ],
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 80),
        FaIcon(FontAwesomeIcons.chartPie, size: 48, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3)),
        const SizedBox(height: 16),
        Text('هنوز تراکنشی ثبت نشده', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 16, color: colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        Text('پس از همگام‌سازی پیامک‌ها، آمار اینجا نمایش داده می‌شود', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 13, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7))),
      ],
    );
  }
}
