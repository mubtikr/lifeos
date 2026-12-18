/// Locale-aware date, clock and duration formatting for the Horizon feature.
///
/// Pure Dart on purpose (no `intl` locale-data bootstrap): Horizon renders in
/// goldens and widget tests with no platform locale data loaded, so the same
/// deterministic output must come from the app itself. English uses Latin
/// digits with AM/PM; Arabic uses Arabic-Indic digits with ص/م, Egyptian
/// Gregorian month names and Arabic weekday names (T-W6-01, Doc 01 §8-16).
library;

const _arabicMonths = <String>[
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

const _englishMonths = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// 1 = Monday … 7 = Sunday (matches [DateTime.weekday]).
const _arabicWeekdays = <String>[
  '',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const _englishWeekdays = <String>[
  '',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _arabicWeekdaysShort = <String>[
  '',
  'اثنين',
  'ثلاثاء',
  'أربعاء',
  'خميس',
  'جمعة',
  'سبت',
  'أحد',
];

const _englishWeekdaysShort = <String>[
  '',
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const _arabicDigits = <String>[
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

/// Converts ASCII digits in [input] to Arabic-Indic digits when [isArabic].
String horizonDigits(String input, {required bool isArabic}) {
  if (!isArabic) return input;
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x30 && rune <= 0x39) {
      buffer.write(_arabicDigits[rune - 0x30]);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Wraps [value] in Unicode LTR isolates (LRI…PDI) so Latin identifiers,
/// emails and clock ranges keep their order inside an RTL sentence.
String horizonLtrIsolate(String value) => '\u2066$value\u2069';

/// Locale-aware 12-hour clock, e.g. `2:05 PM` / `٢:٠٥ م`.
String horizonClock(DateTime instant, {required bool isArabic}) {
  final period = instant.hour < 12
      ? (isArabic ? 'ص' : 'AM')
      : (isArabic ? 'م' : 'PM');
  final hour12 = instant.hour % 12 == 0 ? 12 : instant.hour % 12;
  final minute = instant.minute.toString().padLeft(2, '0');
  final raw = '$hour12:$minute $period';
  return horizonDigits(raw, isArabic: isArabic);
}

/// Locale-aware clock range, e.g. `9:00 AM – 9:30 AM`.
String horizonClockRange(
  DateTime start,
  DateTime end, {
  required bool isArabic,
}) {
  final from = horizonClock(start, isArabic: isArabic);
  final to = horizonClock(end, isArabic: isArabic);
  return '$from – $to';
}

/// Long civil date, e.g. `Saturday 12 December` / `السبت ١٢ ديسمبر`.
String horizonDate(DateTime day, {required bool isArabic}) {
  final weekday = isArabic
      ? _arabicWeekdays[day.weekday]
      : _englishWeekdays[day.weekday];
  final month = isArabic
      ? _arabicMonths[day.month - 1]
      : _englishMonths[day.month - 1];
  final raw = '$weekday ${day.day} $month';
  return horizonDigits(raw, isArabic: isArabic);
}

/// Short civil date, e.g. `12 Dec` / `١٢ ديسمبر`.
String horizonShortDate(DateTime day, {required bool isArabic}) {
  final month = isArabic
      ? _arabicMonths[day.month - 1]
      : _englishMonths[day.month - 1];
  final raw = '${day.day} $month';
  return horizonDigits(raw, isArabic: isArabic);
}

/// Short weekday name for the day strip, e.g. `Sat` / `سبت`.
String horizonWeekdayShort(DateTime day, {required bool isArabic}) {
  return isArabic
      ? _arabicWeekdaysShort[day.weekday]
      : _englishWeekdaysShort[day.weekday];
}

/// Compact duration, e.g. `3h 40m` / `٣ س ٤٠ د`. Negative spans clamp to zero.
String horizonSpan(Duration duration, {required bool isArabic}) {
  final total = duration.isNegative ? Duration.zero : duration;
  final hours = total.inHours;
  final minutes = total.inMinutes % 60;
  final parts = <String>[];
  if (hours > 0) {
    parts.add(
      isArabic ? '${horizonDigits('$hours', isArabic: true)} س' : '${hours}h',
    );
  }
  if (minutes > 0 || parts.isEmpty) {
    parts.add(
      isArabic
          ? '${horizonDigits('$minutes', isArabic: true)} د'
          : '${minutes}m',
    );
  }
  return parts.join(' ');
}

/// Human countdown, e.g. `in 1h 12m` / `بعد ١ س ١٢ د`.
String horizonCountdown(Duration duration, {required bool isArabic}) {
  if (duration.isNegative || duration == Duration.zero) {
    return isArabic ? 'الآن' : 'now';
  }
  if (duration.inMinutes < 1) {
    return isArabic ? 'أقل من دقيقة' : 'less than a minute';
  }
  final span = horizonSpan(duration, isArabic: isArabic);
  return isArabic ? 'بعد $span' : 'in $span';
}
