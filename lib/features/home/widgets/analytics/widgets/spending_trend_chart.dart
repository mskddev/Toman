import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../../analytics/models/trend_data.dart';

enum TrendPeriod { week, month, year }

class SpendingTrendChart extends StatefulWidget {
  final List<ChartDataPoint> weekData;
  final List<ChartDataPoint> monthData;
  final List<ChartDataPoint> yearData;

  const SpendingTrendChart({
    super.key,
    required this.weekData,
    required this.monthData,
    required this.yearData,
  });

  @override
  State<SpendingTrendChart> createState() => _SpendingTrendChartState();
}

class _SpendingTrendChartState extends State<SpendingTrendChart> {
  TrendPeriod _selectedPeriod = TrendPeriod.week;

  List<ChartDataPoint> get _currentData {
    switch (_selectedPeriod) {
      case TrendPeriod.week: return widget.weekData;
      case TrendPeriod.month: return widget.monthData;
      case TrendPeriod.year: return widget.yearData;
    }
  }

  String get _periodLabel {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case TrendPeriod.week: return 'هفته جاری';
      case TrendPeriod.month: return DateFormat('MMMM', 'fa').format(now);
      case TrendPeriod.year: return DateFormat('yyyy').format(now);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final data = _currentData;
    if (data.isEmpty) return const SizedBox.shrink();

    final maxVal = data.map((d) => d.value).reduce((a, b) => a > b ? a : b);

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
              Text('روند هزینه‌ها', style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
              const Spacer(),
              _buildPeriodToggle(context),
            ],
          ),
          const SizedBox(height: 4),
          Text(_periodLabel, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 12, color: colorScheme.onSurfaceVariant)),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxVal * 1.2,
                minY: 0,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= data.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(data[idx].label, style: TextStyle(fontFamily: 'PeydaFaNum', fontSize: 9, color: colorScheme.onSurfaceVariant)),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxVal / 4,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.15),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: data.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final point = entry.value;
                  return BarChartGroupData(
                    x: idx,
                    barRods: [
                      BarChartRodData(
                        toY: point.value.toDouble(),
                        color: const Color(0xFFEF5350),
                        width: _selectedPeriod == TrendPeriod.week ? 14 : 18,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodToggle(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: TrendPeriod.values.map((period) {
          final isSelected = _selectedPeriod == period;
          final labels = {TrendPeriod.week: 'هفته', TrendPeriod.month: 'ماه', TrendPeriod.year: 'سال'};
          return GestureDetector(
            onTap: () => setState(() => _selectedPeriod = period),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF51A2FF) : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                labels[period]!,
                style: TextStyle(
                  fontFamily: 'PeydaFaNum',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}


