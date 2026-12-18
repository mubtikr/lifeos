import 'package:lifeos_ui/src/numerals.dart';
import 'package:material_ui/material_ui.dart';

/// Maps a directional Material icon to its RTL mirror (Doc 01 §8-11).
IconData directionalIconData(IconData icon, TextDirection direction) {
  if (direction != TextDirection.rtl) return icon;
  return switch (icon) {
    Icons.arrow_back => Icons.arrow_forward,
    Icons.arrow_forward => Icons.arrow_back,
    Icons.arrow_back_ios => Icons.arrow_forward_ios,
    Icons.arrow_forward_ios => Icons.arrow_back_ios,
    Icons.chevron_right => Icons.chevron_left,
    Icons.chevron_left => Icons.chevron_right,
    Icons.keyboard_arrow_right => Icons.keyboard_arrow_left,
    Icons.keyboard_arrow_left => Icons.keyboard_arrow_right,
    Icons.navigate_next => Icons.navigate_before,
    Icons.navigate_before => Icons.navigate_next,
    Icons.send => Icons.send,
    _ => icon,
  };
}

/// Icon that mirrors automatically in RTL layouts.
class DirectionalIcon extends StatelessWidget {
  /// Creates a directional icon.
  const DirectionalIcon({
    required this.icon,
    this.size,
    this.color,
    this.semanticLabel,
    super.key,
  });

  /// Base LTR glyph.
  final IconData icon;

  /// Icon size.
  final double? size;

  /// Icon colour.
  final Color? color;

  /// Optional semantic label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Icon(
      directionalIconData(icon, Directionality.of(context)),
      size: size,
      color: color,
      semanticLabel: semanticLabel,
    );
  }
}

/// Spec vocabulary alias for [DirectionalIcon].
typedef LifeOsDirectionalIcon = DirectionalIcon;

/// Wraps an LTR value (amounts, times, handles) in bidi isolate controls so
/// it renders correctly inside RTL (Arabic) text (Doc 01 §8-11).
String bidiIsolateLtr(String value) => '\u2066$value\u2069';

/// Wraps an RTL value in bidi isolate controls for LTR contexts.
String bidiIsolateRtl(String value) => '\u2067$value\u2069';

/// Locale-aware formatting helpers shared across modules.
abstract final class LifeOsFormatters {
  /// Formats a monetary amount with grouping, two decimals, the currency
  /// symbol and bidi isolation. Negative values prefix a minus sign.
  ///
  /// Uses western digits with comma grouping for both locales (the app's
  /// canonical ledger format) and isolates the LTR run for RTL contexts.
  static String amount({
    required num value,
    required String currencySymbol,
    bool symbolBefore = true,
  }) {
    final negative = value < 0;
    final fixed = value.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final digits = parts.first;
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
      grouped.write(digits[i]);
    }
    final formatted = '$grouped.${parts.last}';
    final signed = negative ? '-$formatted' : formatted;
    final text = symbolBefore
        ? '$currencySymbol$signed'
        : '$signed $currencySymbol';
    return bidiIsolateLtr(text);
  }

  /// Medium date formatted in the active locale (e.g. `Dec 16, 2026`).
  static String date(BuildContext context, DateTime date) {
    final localized = MaterialLocalizations.of(context).formatMediumDate(date);
    return bidiIsolateLtr(localized);
  }

  /// Clock time formatted in the active locale (e.g. `14:05`).
  static String time(BuildContext context, DateTime time) {
    final localized = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time),
      alwaysUse24HourFormat: true,
    );
    return bidiIsolateLtr(localized);
  }
}

/// Tabular amount text with bidi isolation and semantics.
class LifeOsAmountText extends StatelessWidget {
  /// Creates an amount text.
  const LifeOsAmountText({
    required this.value,
    required this.currencySymbol,
    this.style,
    this.symbolBefore = true,
    this.textAlign,
    super.key,
  });

  /// Numeric amount.
  final num value;

  /// Currency symbol (e.g. `EGP`).
  final String currencySymbol;

  /// Text style; tabular figures are applied automatically.
  final TextStyle? style;

  /// Whether the symbol precedes the number.
  final bool symbolBefore;

  /// Optional alignment.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final text = LifeOsFormatters.amount(
      value: value,
      currencySymbol: currencySymbol,
      symbolBefore: symbolBefore,
    );
    return Text(
      text,
      textAlign: textAlign,
      style: tabularNumerals(style ?? DefaultTextStyle.of(context).style),
    );
  }
}

/// Tabular, bidi-safe localized date text.
class LifeOsDateText extends StatelessWidget {
  /// Creates a date text.
  const LifeOsDateText({
    required this.date,
    this.style,
    this.textAlign,
    super.key,
  });

  /// Date to format.
  final DateTime date;

  /// Optional style.
  final TextStyle? style;

  /// Optional alignment.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Text(
      LifeOsFormatters.date(context, date),
      textAlign: textAlign,
      style: tabularNumerals(style ?? DefaultTextStyle.of(context).style),
    );
  }
}
