/// Small pure formatting helpers for regimen/lab displays (TASK-304B).
///
/// Kept separate from widgets so the copy logic (exact minutes, clock times,
/// remaining-time words) is unit-tested without a widget tree.
library;

/// Local wall-clock time as `HH:MM` (tabular-ready).
String formatClock(DateTime at) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(at.hour)}:${two(at.minute)}';
}

/// Short local date as `YYYY-MM-DD`.
String formatShortDate(DateTime at) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = at.year.toString().padLeft(4, '0');
  return '$year-${two(at.month)}-${two(at.day)}';
}

/// Whole minutes from `from` to `to`, clamped at zero.
int minutesUntil(DateTime from, DateTime to) {
  final diff = to.difference(from);
  if (diff <= Duration.zero) return 0;
  return (diff.inSeconds / Duration.secondsPerMinute).ceil();
}

/// The user's local civil date as `YYYY-MM-DD` — the `date` query parameter
/// the stack and logs endpoints resolve through the user's timezone
/// (`local_day_bounds`). Deriving it from UTC would send yesterday's date
/// around local midnight.
String todayLocalDate(DateTime now) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = now.year.toString().padLeft(4, '0');
  return '$year-${two(now.month)}-${two(now.day)}';
}

/// Human label for a regimen urgency tier wire value.
String dosageSummary(String? amount, String? unit) {
  final parts = [
    if (amount != null && amount.trim().isNotEmpty) amount.trim(),
    if (unit != null && unit.trim().isNotEmpty) unit.trim(),
  ];
  return parts.join(' ');
}

/// Title-cases a snake_case biomarker key (`free_t4` → `Free T4`,
/// `vitamin_d` → `Vitamin D`, `tsh` → `TSH`).
String biomarkerLabel(String key) {
  const known = {
    'tsh': 'TSH',
    'free_t4': 'Free T4',
    't4': 'T4',
    'vitamin_d': 'Vitamin D',
    'ferritin': 'Ferritin',
    'b12': 'B12',
    'hba1c': 'HbA1c',
    'ldl': 'LDL',
    'hdl': 'HDL',
    'triglycerides': 'Triglycerides',
    'cholesterol': 'Cholesterol',
  };
  final normalized = key.trim().toLowerCase();
  final match = known[normalized];
  if (match != null) return match;
  final words = normalized
      .split(RegExp(r'[_\s-]+'))
      .where((word) => word.isNotEmpty)
      .map(
        (word) => word.length <= 3 && _allDigits(word)
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .toList();
  return words.isEmpty ? key : words.join(' ');
}

bool _allDigits(String value) => RegExp(r'^\d+$').hasMatch(value);
