import 'package:shamsi_date/shamsi_date.dart';

class DailyTotal {
  final DateTime date;
  final int income;
  final int expense;

  DailyTotal({
    required this.date,
    required this.income,
    required this.expense,
  });

  Jalali get jalaliDate => Jalali.fromDateTime(date);
}
