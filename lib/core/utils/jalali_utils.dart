import 'package:shamsi_date/shamsi_date.dart';

int jalaliYear(DateTime dt) => Jalali.fromDateTime(dt).year;
int jalaliMonth(DateTime dt) => Jalali.fromDateTime(dt).month;
int jalaliDay(DateTime dt) => Jalali.fromDateTime(dt).day;

({int year, int month, int day}) jalaliDateTuple(DateTime dt) {
  final j = Jalali.fromDateTime(dt);
  return (year: j.year, month: j.month, day: j.day);
}

DateTime jalaliMonthStart(int year, int month) =>
    Jalali(year, month, 1).toDateTime();

DateTime jalaliMonthEnd(int year, int month) {
  if (month == 12) {
    return Jalali(year + 1, 1, 1).toDateTime();
  }
  return Jalali(year, month + 1, 1).toDateTime();
}

DateTime currentJalaliMonthStart() {
  final now = Jalali.now();
  return Jalali(now.year, now.month, 1).toDateTime();
}

DateTime currentJalaliMonthEnd() {
  final now = Jalali.now();
  return jalaliMonthEnd(now.year, now.month);
}

DateTime previousJalaliMonthStart() {
  final now = Jalali.now();
  if (now.month == 1) {
    return Jalali(now.year - 1, 12, 1).toDateTime();
  }
  return Jalali(now.year, now.month - 1, 1).toDateTime();
}

DateTime previousJalaliMonthEnd() {
  final now = Jalali.now();
  return jalaliMonthEnd(now.year, now.month - 1);
}

int jalaliMonthDays(int year, int month) {
  if (month <= 6) return 31;
  if (month <= 11) return 30;
  return Jalali(year + 1, 1, 1)
      .toDateTime()
      .difference(Jalali(year, 12, 1).toDateTime())
      .inDays;
}

String formatJalaliDate(DateTime dt, {bool persianDigits = false}) {
  final j = Jalali.fromDateTime(dt);
  final f = j.formatter;
  final result = '${f.yyyy}/${f.mm}/${f.dd}';
  return persianDigits ? _toPersianDigits(result) : result;
}

String formatJalaliDateTime(DateTime dt, {bool persianDigits = false}) {
  final j = Jalali.fromDateTime(dt);
  final f = j.formatter;
  final result =
      '${f.yyyy}/${f.mm}/${f.dd} ${_twoDigits(dt.hour)}:${_twoDigits(dt.minute)}';
  return persianDigits ? _toPersianDigits(result) : result;
}

String formatJalaliMonthName(DateTime dt) {
  return Jalali.fromDateTime(dt).formatter.mN;
}

String formatJalaliMonthYear(DateTime dt) {
  final j = Jalali.fromDateTime(dt);
  return '${j.formatter.mN} ${j.formatter.yyyy}';
}

String formatJalaliDayLabel(DateTime dt) {
  final j = Jalali.fromDateTime(dt);
  return '${j.formatter.mm}/${j.formatter.dd}';
}

String _twoDigits(int n) => n.toString().padLeft(2, '0');

String _toPersianDigits(String input) {
  const en = '0123456789';
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  return input.replaceAllMapped(
    RegExp(r'[0-9]'),
    (m) => fa[en.indexOf(m.group(0)!)],
  );
}
