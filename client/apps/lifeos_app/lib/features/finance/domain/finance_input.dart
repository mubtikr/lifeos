/// Locale-aware money and date input helpers for Finance forms.
///
/// Amount parsing accepts Arabic-Indic digits (`٤٥٠`), the Arabic decimal
/// separator (`٫`), thousands separators (`1,500` / `1٬500`) and comma
/// decimals (`12,50`) without ever touching binary floats (Doc 03 §4.3).
library;

import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';

/// Parses a human-entered money string into an [ExactDecimal].
///
/// Returns `null` for empty, malformed (`NaN`, `1.2.3`), or — unless
/// [allowNegative] — negative input. Zero is allowed.
ExactDecimal? parseMoneyInput(String raw, {bool allowNegative = false}) {
  var text = raw.trim().replaceAll('\u00A0', '').replaceAll(' ', '');
  text = text.replaceAll('٬', '');
  if (text.isEmpty) return null;
  final hasDot = text.contains('.') || text.contains('٫');
  if (text.contains(',')) {
    if (hasDot) {
      // Both separators: commas are grouping.
      text = text.replaceAll(',', '');
    } else {
      final parts = text.split(',');
      if (parts.length > 2) {
        // Multiple commas: grouping only.
        text = text.replaceAll(',', '');
      } else if (parts.length == 2) {
        final fraction = parts[1];
        final whole = parts[0].startsWith('-') || parts[0].startsWith('+')
            ? parts[0].substring(1)
            : parts[0];
        // `1,500` / `12,000` are thousands; `12,50` / `0,5` are decimals.
        final looksGrouped =
            fraction.length == 3 && whole.isNotEmpty && whole.length <= 3;
        text = looksGrouped
            ? '${parts[0]}${parts[1]}'
            : '${parts[0]}.${parts[1]}';
      }
    }
  }
  final parsed = ExactDecimal.tryParse(text);
  if (parsed == null) return null;
  if (!allowNegative && parsed.isNegative) return null;
  return parsed;
}

/// True when [raw] parses as zero or more (the create-wallet contract).
bool isValidOpeningBalance(String raw) => parseMoneyInput(raw) != null;

/// Formats an exact decimal for prefilling an editable amount field.
String formatMoneyForInput(ExactDecimal value) {
  final storage = value.toStorageString();
  final trimmed = storage
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return trimmed.isEmpty ? '0' : trimmed;
}

/// Formats an ISO `YYYY-MM-DD` date for a date field/label without relying on
/// locale data initialization.
String formatIsoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Parses `YYYY-MM-DD` (or an ISO timestamp prefix) leniently.
DateTime? parseIsoDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final text = raw.trim();
  final direct = DateTime.tryParse(text);
  if (direct != null) return direct.toUtc();
  final parts = text.split('-');
  if (parts.length == 3) {
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year != null && month != null && day != null) {
      return DateTime.utc(year, month, day);
    }
  }
  return null;
}
