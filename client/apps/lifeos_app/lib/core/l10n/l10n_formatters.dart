/// Locale-aware number, currency, date, time, duration, relative-date and
/// list formatters for the LifeOS en/ar UI.
///
/// Built on `intl` and the generated [AppLocalizations] ICU plural/select
/// strings. All methods normalize any Arabic locale variant to bare `ar` so
/// digits stay Western (`0–9`) per the Arabic style guide.
library;

import 'package:intl/intl.dart';
import 'package:lifeos_app/core/l10n/l10n_bidi.dart';
import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Formatting helpers bound to a normalized locale (`en` or `ar`).
class LifeOsFormats {
  /// Creates formatters for [locale].
  LifeOsFormats(Locale locale)
    : localeCode = normalizedLanguageCode(locale),
      _l10n = lookupAppLocalizations(normalizedLocale(locale));

  /// Creates formatters from the active [BuildContext] locale.
  factory LifeOsFormats.of(BuildContext context) =>
      LifeOsFormats(Localizations.localeOf(context));

  /// Normalized language code, `en` or `ar`.
  final String localeCode;

  final AppLocalizations _l10n;

  /// Whether the active locale is Arabic.
  bool get isArabic => localeCode == 'ar';

  /// The localized [AppLocalizations] bundled with this formatter.
  AppLocalizations get l10n => _l10n;

  // ------------------------------------------------------------- Numbers

  /// Formats [value] with locale grouping and optional fixed fraction digits.
  String number(num value, {int? decimalDigits}) {
    final format = decimalDigits == null
        ? NumberFormat.decimalPattern(localeCode)
        : NumberFormat.decimalPatternDigits(
            locale: localeCode,
            decimalDigits: decimalDigits,
          );
    return format.format(value);
  }

  /// Formats an integer with locale grouping and no fraction digits.
  String integer(int value) => NumberFormat.decimalPatternDigits(
    locale: localeCode,
    decimalDigits: 0,
  ).format(value);

  /// Formats a fraction (`0.42`) as a localized percentage (`42%`).
  String percent(num fraction, {int decimalDigits = 0}) =>
      NumberFormat.decimalPercentPattern(
        locale: localeCode,
        decimalDigits: decimalDigits,
      ).format(fraction);

  /// Formats a signed decimal amount without a currency symbol.
  ///
  /// Positive values get a leading `+` when [explicitPlus] is true.
  /// Negative values use a true minus sign (U+2212).
  String signedNumber(
    num value, {
    int decimalDigits = 2,
    bool explicitPlus = false,
  }) {
    final digits = NumberFormat.decimalPatternDigits(
      locale: localeCode,
      decimalDigits: decimalDigits,
    );
    if (value < 0) return '−${digits.format(value.abs())}';
    final formatted = digits.format(value);
    if (explicitPlus && value > 0) return '+$formatted';
    return formatted;
  }

  /// Currency symbol used in prose for [code] in the active locale.
  String currencySymbol(String code) {
    final upper = code.toUpperCase();
    if (isArabic && upper == 'EGP') return 'ج.م';
    return upper;
  }

  /// Formats [value] as a localized currency amount.
  ///
  /// English: `EGP 1,234.50`; Arabic: `1,234.50 ج.م` (symbol after amount).
  /// Wrap the result with [ltrIsolate] when embedded in Arabic prose.
  String currency(
    num value, {
    String code = 'EGP',
    bool useSymbol = true,
  }) {
    final amount = number(value, decimalDigits: 2);
    final symbol = useSymbol ? currencySymbol(code) : code.toUpperCase();
    return isArabic ? '$amount $symbol' : '$symbol $amount';
  }

  /// Formats a signed currency amount inside an LTR isolate so the sign and
  /// digits keep their visual order in RTL Arabic.
  String signedAmount(
    num value, {
    String code = 'EGP',
    bool explicitPlus = true,
  }) {
    final formatted = currency(value.abs(), code: code);
    final sign = value < 0
        ? '−'
        : value > 0 && explicitPlus
        ? '+'
        : '';
    return ltrIsolate('$sign$formatted');
  }

  // --------------------------------------------------------------- Dates

  /// Full localized date, e.g. `Dec 12, 2026` / `12 ديسمبر 2026`.
  String date(DateTime value) =>
      DateFormat.yMMMMd(localeCode).format(value.toLocal());

  /// Short localized date with weekday, e.g. `Thu, Dec 17`.
  String dateWithWeekday(DateTime value) =>
      DateFormat.MMMEd(localeCode).format(value.toLocal());

  /// Localized month and year, e.g. `December 2026` / `ديسمبر 2026`.
  String monthYear(DateTime value) =>
      DateFormat.yMMMM(localeCode).format(value.toLocal());

  /// Short localized weekday name (`Thu` / `خم`).
  String weekdayShort(DateTime value) =>
      DateFormat.E(localeCode).format(value.toLocal());

  /// Localized clock time, e.g. `5:30 PM` / `5:30 م`.
  String time(DateTime value) =>
      DateFormat.jm(localeCode).format(value.toLocal());

  /// 24-hour localized clock time (`16:15`), for dense timelines.
  String time24(DateTime value) =>
      DateFormat.Hm(localeCode).format(value.toLocal());

  /// Localized date and time.
  String dateTime(DateTime value) =>
      DateFormat.yMMMMd(localeCode).add_jm().format(value.toLocal());

  /// Localized time range wrapped in an LTR isolate so `start–end` stays
  /// left-to-right in RTL Arabic.
  String timeRange(DateTime start, DateTime end) =>
      ltrIsolate('${time(start)} – ${time(end)}');

  /// Relative day label (`Today` / `اليوم`, `Yesterday` / `أمس`,
  /// `Tomorrow` / `غدًا`) or the full localized date otherwise.
  String relativeDate(DateTime value, {DateTime? now}) {
    final local = value.toLocal();
    final reference = (now ?? DateTime.now()).toLocal();
    final day = DateTime(local.year, local.month, local.day);
    final today = DateTime(reference.year, reference.month, reference.day);
    final difference = day.difference(today).inDays;
    final kind = switch (difference) {
      0 => 'today',
      -1 => 'yesterday',
      1 => 'tomorrow',
      _ => 'other',
    };
    return _l10n.relativeDate(
      kind,
      kind == 'other' ? date(local) : '',
    );
  }

  // ----------------------------------------------------------- Durations

  /// Localized full duration using ICU plurals, e.g. `6 hours 20 minutes` /
  /// `6 ساعات و20 دقيقة`. Negative durations clamp to zero.
  String duration(Duration value) {
    final safe = value.isNegative ? Duration.zero : value;
    final hours = safe.inMinutes ~/ 60;
    final minutes = safe.inMinutes.remainder(60);
    if (hours == 0) return _l10n.durationMinutes(minutes);
    if (minutes == 0) return _l10n.durationHours(hours);
    return _l10n.durationJoin(
      _l10n.durationHours(hours),
      _l10n.durationMinutes(minutes),
    );
  }

  // ---------------------------------------------------------------- Lists

  /// Joins items with locale-appropriate punctuation and conjunction.
  ///
  /// English: `a, b and c`; Arabic: `أ، ب و ج`.
  String joinList(List<String> items) {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first;
    if (items.length == 2) return _l10n.listJoinLast(items[0], items[1]);
    final head = items
        .sublist(0, items.length - 1)
        .join(
          isArabic ? '، ' : ', ',
        );
    return _l10n.listJoinLast(head, items.last);
  }
}
