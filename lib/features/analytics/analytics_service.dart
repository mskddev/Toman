import '../../database/app_database.dart';
import 'calculators/calendar_calculator.dart';
import 'models/analytics_result.dart';

class AnalyticsService {
  final _calendarCalculator = CalendarCalculator();

  AnalyticsResult computeAnalytics(List<Transaction> transactions, DateTime now) {
    final calendarResult = _calendarCalculator.compute(transactions, now);

    return AnalyticsResult(
      dailyTotals: calendarResult.dailyTotals,
    );
  }
}
