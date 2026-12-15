/// Exact decimal arithmetic for money in the Finance feature.
///
/// Doc 03 §4.3 "Exact Decimal Precision Rule": no floating-point arithmetic
/// for balances, amounts, cashflow or runway. Values are represented as a
/// [BigInt] scaled by 10^4 — the same scale as PostgreSQL `NUMERIC(18,4)`
/// (Doc 07 §2). The API carries decimal strings; this helper parses, adds,
/// subtracts, divides and formats them without ever touching a `double`
/// (TASK-204B plan D8, E25).
library;

import 'package:meta/meta.dart';

/// An immutable exact decimal with four fractional digits.
@immutable
class ExactDecimal implements Comparable<ExactDecimal> {
  const ExactDecimal._(this.scaled);

  /// Parses a decimal string such as `185.00`, `1,120`, `-3.5` or `٤٥٠`.
  ///
  /// Throws [FormatException] when [raw] is not a valid decimal number.
  factory ExactDecimal.parse(String raw) {
    var text = _normalizeDigits(raw.trim());
    if (text.isEmpty) {
      throw const FormatException('empty decimal');
    }
    var negative = false;
    if (text.startsWith('-')) {
      negative = true;
      text = text.substring(1);
    } else if (text.startsWith('+')) {
      text = text.substring(1);
    }
    text = text.replaceAll(',', '');
    if (text.isEmpty) {
      throw FormatException('invalid decimal: $raw');
    }
    final parts = text.split('.');
    if (parts.length > 2) {
      throw FormatException('invalid decimal: $raw');
    }
    final wholeText = parts[0].isEmpty ? '0' : parts[0];
    final whole = int.tryParse(wholeText);
    if (whole == null || whole < 0) {
      throw FormatException('invalid decimal: $raw');
    }
    var fractionText = parts.length == 2 ? parts[1] : '';
    if (fractionText.length > 4) {
      fractionText = fractionText.substring(0, 4);
    }
    fractionText = fractionText.padRight(4, '0');
    final fraction = fractionText.isEmpty ? 0 : int.parse(fractionText);
    final magnitude = BigInt.from(whole) * _scale + BigInt.from(fraction);
    return ExactDecimal._(negative ? -magnitude : magnitude);
  }

  /// Creates a value from an integer amount (e.g. months in tenths).
  factory ExactDecimal.fromInt(int value) =>
      ExactDecimal._(BigInt.from(value) * _scale);

  /// Zero.
  static final ExactDecimal zero = ExactDecimal._(BigInt.zero);

  static final BigInt _scale = BigInt.from(10000);
  static final BigInt _ten = BigInt.from(10);

  /// The value multiplied by 10^4.
  final BigInt scaled;

  /// Parses [raw] and returns null instead of throwing on malformed input.
  static ExactDecimal? tryParse(String? raw) {
    if (raw == null) return null;
    try {
      return ExactDecimal.parse(raw);
    } on FormatException {
      return null;
    }
  }

  static String _normalizeDigits(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + (rune - 0x0660));
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + (rune - 0x06F0));
      } else if (rune == 0x066B) {
        buffer.write('.');
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  /// Sum of this and [other].
  ExactDecimal operator +(ExactDecimal other) =>
      ExactDecimal._(scaled + other.scaled);

  /// Difference of this and [other].
  ExactDecimal operator -(ExactDecimal other) =>
      ExactDecimal._(scaled - other.scaled);

  /// Additive inverse.
  ExactDecimal operator -() => ExactDecimal._(-scaled);

  /// True when the value is below zero.
  bool get isNegative => scaled.isNegative;

  /// True when the value is exactly zero.
  bool get isZero => scaled == BigInt.zero;

  /// True when the value is strictly positive.
  bool get isPositive => scaled > BigInt.zero;

  /// Multiplies by a whole number [factor].
  ExactDecimal multiplyInt(int factor) =>
      ExactDecimal._(scaled * BigInt.from(factor));

  /// Divides by a positive whole number [divisor], rounding half-up at the
  /// fourth decimal digit.
  ExactDecimal divideInt(int divisor) {
    if (divisor <= 0) {
      throw ArgumentError.value(divisor, 'divisor', 'must be positive');
    }
    final d = BigInt.from(divisor);
    final negative = scaled.isNegative;
    final magnitude = scaled.abs();
    var quotient = magnitude ~/ d;
    final remainder = magnitude % d;
    if (remainder * BigInt.two >= d) {
      quotient += BigInt.one;
    }
    return ExactDecimal._(negative ? -quotient : quotient);
  }

  /// Divides this by [divisor] and returns the quotient truncated towards
  /// zero in tenths (used for "months of runway", one decimal place).
  int quotientTenths(ExactDecimal divisor) {
    if (divisor.scaled == BigInt.zero) {
      throw ArgumentError.value(divisor, 'divisor', 'must be non-zero');
    }
    return ((scaled * _ten) ~/ divisor.scaled).toInt();
  }

  /// Formats with two decimals and thousands separators, e.g. `12,350.50`.
  ///
  /// A leading minus is rendered when the value is negative and [signed] is
  /// true.
  String format({bool signed = true}) {
    final negative = scaled.isNegative;
    final magnitude = scaled.abs();
    final whole = magnitude ~/ _scale;
    final fraction = magnitude % _scale;
    final cents = (fraction + BigInt.from(50)) ~/ BigInt.from(100);
    final roundedWhole = whole + cents ~/ BigInt.from(100);
    final centPart = cents % BigInt.from(100);
    final grouped = _group(roundedWhole.toString());
    final body = '$grouped.${centPart.toString().padLeft(2, '0')}';
    return negative && signed ? '-$body' : body;
  }

  /// Formats with four decimals without grouping (storage form).
  String toStorageString() {
    final negative = scaled.isNegative;
    final magnitude = scaled.abs();
    final whole = magnitude ~/ _scale;
    final fraction = (magnitude % _scale).toString().padLeft(4, '0');
    return '${negative ? '-' : ''}$whole.$fraction';
  }

  /// Formats an integer count of tenths as `9.5` (months of runway).
  static String formatTenths(int tenths) {
    final negative = tenths.isNegative;
    final magnitude = tenths.abs();
    final whole = magnitude ~/ 10;
    final part = magnitude % 10;
    return '${negative ? '-' : ''}$whole.$part';
  }

  static String _group(String digits) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  @override
  int compareTo(ExactDecimal other) => scaled.compareTo(other.scaled).sign;

  @override
  bool operator ==(Object other) =>
      other is ExactDecimal && other.scaled == scaled;

  @override
  int get hashCode => scaled.hashCode;

  @override
  String toString() => format();
}
