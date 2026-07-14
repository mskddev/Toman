import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../database/app_database.dart';
import '../../../database/repositories/transaction_repository.dart';
import '../../banks/services/bank_connection_repository.dart';

class AnalyticsTab extends StatelessWidget {
  final TransactionRepository transactionRepository;
  final BankConnectionRepository bankConnectionRepository;

  const AnalyticsTab({
    super.key,
    required this.transactionRepository,
    required this.bankConnectionRepository,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final formatter = NumberFormat.decimalPattern('fa');

    return SafeArea(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'آمار و تحلیل',
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Income vs Expense summary cards
              StreamBuilder<List<Transaction>>(
                stream: transactionRepository.watchAllTransactions(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return _buildEmptyState(colorScheme, isDark);
                  }

                  final transactions = snapshot.data!;
                  
                  // Calculate totals
                  int totalIncome = 0;
                  int totalExpense = 0;
                  int transactionCount = transactions.length;
                  final Map<String, int> dailyIncome = {};
                  final Map<String, int> dailyExpense = {};
                  final Map<String, int> categoryCount = {};

                  for (final t in transactions) {
                    if (t.amount > 0) {
                      totalIncome += t.amount;
                    } else {
                      totalExpense += t.amount.abs();
                    }

                    // Daily grouping
                    final dayKey = DateFormat('MM/dd').format(t.createdAt);
                    if (t.amount > 0) {
                      dailyIncome[dayKey] = (dailyIncome[dayKey] ?? 0) + t.amount;
                    } else {
                      dailyExpense[dayKey] = (dailyExpense[dayKey] ?? 0) + t.amount.abs();
                    }

                    // Category grouping
                    final cat = t.type;
                    categoryCount[cat] = (categoryCount[cat] ?? 0) + 1;
                  }

                  // Get last 7 unique days
                  final allDays = <String>{...dailyIncome.keys, ...dailyExpense.keys}.toList();
                  allDays.sort();
                  final last7Days = allDays.length > 7 ? allDays.sublist(allDays.length - 7) : allDays;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Income / Expense / Count row
                      Row(
                        children: [
                          Expanded(child: _buildSummaryCard(
                            icon: FontAwesomeIcons.arrowDown,
                            iconColor: const Color(0xFF4CAF50),
                            title: 'دریافتی',
                            value: formatter.format(totalIncome),
                            suffix: 'تومان',
                            colorScheme: colorScheme,
                            isDark: isDark,
                          )),
                          const SizedBox(width: 12),
                          Expanded(child: _buildSummaryCard(
                            icon: FontAwesomeIcons.arrowUp,
                            iconColor: const Color(0xFFEF5350),
                            title: 'پرداختی',
                            value: formatter.format(totalExpense),
                            suffix: 'تومان',
                            colorScheme: colorScheme,
                            isDark: isDark,
                          )),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _buildSummaryCard(
                            icon: FontAwesomeIcons.arrowRightArrowLeft,
                            iconColor: const Color(0xFF51A2FF),
                            title: 'تعداد تراکنش‌ها',
                            value: formatter.format(transactionCount),
                            suffix: 'عدد',
                            colorScheme: colorScheme,
                            isDark: isDark,
                          )),
                          const SizedBox(width: 12),
                          Expanded(child: _buildSummaryCard(
                            icon: FontAwesomeIcons.scaleBalanced,
                            iconColor: totalIncome >= totalExpense
                                ? const Color(0xFF4CAF50)
                                : const Color(0xFFEF5350),
                            title: 'تراز',
                            value: formatter.format((totalIncome - totalExpense).abs()),
                            suffix: totalIncome >= totalExpense ? 'مثبت' : 'منفی',
                            colorScheme: colorScheme,
                            isDark: isDark,
                          )),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Bar chart - last 7 days
                      if (last7Days.isNotEmpty) ...[
                        Text(
                          'نمودار ۷ روز اخیر',
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildBarChart(
                          last7Days,
                          dailyIncome,
                          dailyExpense,
                          colorScheme,
                          isDark,
                          formatter,
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Category breakdown
                      Text(
                        'دسته‌بندی تراکنش‌ها',
                        style: TextStyle(
                          fontFamily: 'PeydaFaNum',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...categoryCount.entries.map((entry) {
                        return _buildCategoryRow(
                          _translateType(entry.key),
                          entry.value,
                          transactionCount,
                          colorScheme,
                          isDark,
                        );
                      }),

                      const SizedBox(height: 120),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 64),
      child: Column(
        children: [
          FaIcon(
            FontAwesomeIcons.chartPie,
            size: 48,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'هنوز تراکنشی ثبت نشده',
            style: TextStyle(
              fontFamily: 'PeydaFaNum',
              fontSize: 16,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'پس از همگام‌سازی پیامک‌ها، آمار اینجا نمایش داده می‌شود',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'PeydaFaNum',
              fontSize: 13,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required FaIconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required String suffix,
    required ColorScheme colorScheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              FaIcon(icon, size: 14, color: iconColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'PeydaFaNum',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'PeydaFaNum',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            suffix,
            style: TextStyle(
              fontFamily: 'PeydaFaNum',
              fontSize: 11,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(
    List<String> days,
    Map<String, int> dailyIncome,
    Map<String, int> dailyExpense,
    ColorScheme colorScheme,
    bool isDark,
    NumberFormat formatter,
  ) {
    // Find max value for scaling
    int maxVal = 1;
    for (final day in days) {
      final inc = dailyIncome[day] ?? 0;
      final exp = dailyExpense[day] ?? 0;
      if (inc > maxVal) maxVal = inc;
      if (exp > maxVal) maxVal = exp;
    }

    return Container(
      width: double.infinity,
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
        children: [
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendDot(const Color(0xFF4CAF50), 'دریافتی'),
              const SizedBox(width: 24),
              _buildLegendDot(const Color(0xFFEF5350), 'پرداختی'),
            ],
          ),
          const SizedBox(height: 20),
          // Bars
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((day) {
                final inc = dailyIncome[day] ?? 0;
                final exp = dailyExpense[day] ?? 0;
                final incHeight = (inc / maxVal) * 120;
                final expHeight = (exp / maxVal) * 120;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            // Income bar
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOut,
                              width: 10,
                              height: incHeight.clamp(2.0, 120.0),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4CAF50),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 2),
                            // Expense bar
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOut,
                              width: 10,
                              height: expHeight.clamp(2.0, 120.0),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF5350),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          day,
                          style: TextStyle(
                            fontFamily: 'PeydaFaNum',
                            fontSize: 10,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'PeydaFaNum',
            fontSize: 12,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryRow(
    String label,
    int count,
    int total,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final percentage = (count / total * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.02),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            // Progress bar
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'PeydaFaNum',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: count / total,
                      minHeight: 6,
                      backgroundColor: colorScheme.outlineVariant.withValues(alpha: 0.2),
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF51A2FF)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                Text(
                  '$percentage٪',
                  style: TextStyle(
                    fontFamily: 'PeydaFaNum',
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _translateType(String type) {
    switch (type) {
      case 'income':
        return 'دریافتی';
      case 'expense':
        return 'پرداختی';
      case 'transferIn':
        return 'انتقال دریافتی';
      case 'transferOut':
        return 'انتقال ارسالی';
      default:
        return type;
    }
  }
}
