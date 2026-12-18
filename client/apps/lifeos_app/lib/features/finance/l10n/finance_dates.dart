/// Hand-rolled bilingual date/day formatting for Finance (Chapter 2 §6.4).
///
/// Avoids runtime `intl` locale initialization so widget tests and devices
/// render deterministic Western-digit dates with Arabic month names.
library;

const List<String> _enMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _arMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _enWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _arWeekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// Formats a date as `10 Dec 2026` / `10 ديسمبر 2026`.
String financeDateLabel(
  DateTime date, {
  required bool arabic,
  bool includeYear = true,
}) {
  final utc = date.toUtc();
  final month = arabic
      ? _arMonths[(utc.month - 1).clamp(0, 11)]
      : _enMonths[(utc.month - 1).clamp(0, 11)];
  return includeYear ? '${utc.day} $month ${utc.year}' : '${utc.day} $month';
}

/// Weekday name for a date.
String financeWeekdayLabel(DateTime date, {required bool arabic}) {
  final utc = date.toUtc();
  final index = utc.weekday - 1;
  return arabic ? _arWeekdays[index] : _enWeekdays[index];
}

/// Whether [a] and [b] fall on the same UTC calendar day.
bool isSameFinanceDay(DateTime a, DateTime b) {
  final ua = a.toUtc();
  final ub = b.toUtc();
  return ua.year == ub.year && ua.month == ub.month && ua.day == ub.day;
}

/// Returns the UTC date with the time stripped.
DateTime financeDayOnly(DateTime date) {
  final utc = date.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day);
}

/// Day-group label: Today / Yesterday / localized date.
String financeDayGroupLabel(
  DateTime date,
  DateTime now, {
  required bool arabic,
}) {
  final day = financeDayOnly(date);
  final today = financeDayOnly(now);
  final diff = today.difference(day).inDays;
  if (diff == 0) return arabic ? 'اليوم' : 'Today';
  if (diff == 1) return arabic ? 'أمس' : 'Yesterday';
  return financeDateLabel(date, arabic: arabic);
}
