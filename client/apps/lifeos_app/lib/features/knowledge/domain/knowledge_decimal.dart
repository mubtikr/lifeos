/// Exact decimal arithmetic for the Knowledge feature's money and score
/// strings (Doc 06 §2.3-4: never float for money; the wire format is decimal
/// strings from `NUMERIC(18,4)` / `NUMERIC(5,4)` columns, TASK-402B plan D4).
///
/// Feature-local twin of the finance feature's `ExactDecimal`: values are a
/// [BigInt] scaled by 10^4 — four fractional digits — parsed and formatted
/// without ever touching a `double`.
library;

import 'package:meta/meta.dart';

/// An immutable exact decimal with four fractional digits.
@immutable
class KnowledgeAmount implements Comparable<KnowledgeAmount> {
  const KnowledgeAmount._(this.scaled);

  /// Parses a decimal string such as `299.0000`, `1,120`, `-3.5` or `٤٥٠`.
  ///
  /// Throws [FormatException] when [raw] is not a valid decimal number.
  factory KnowledgeAmount.parse(String raw) {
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
    return KnowledgeAmount._(negative ? -magnitude : magnitude);
  }

  /// Creates a value from an integer amount.
  factory KnowledgeAmount.fromInt(int value) =>
      KnowledgeAmount._(BigInt.from(value) * _scale);

  /// Zero.
  static final KnowledgeAmount zero = KnowledgeAmount._(BigInt.zero);

  static final BigInt _scale = BigInt.from(10000);

  /// The value multiplied by 10^4.
  final BigInt scaled;

  /// Parses [raw] and returns null instead of throwing on malformed input.
  static KnowledgeAmount? tryParse(String? raw) {
    if (raw == null) return null;
    try {
      return KnowledgeAmount.parse(raw);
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
  KnowledgeAmount operator +(KnowledgeAmount other) =>
      KnowledgeAmount._(scaled + other.scaled);

  /// Difference of this and [other].
  KnowledgeAmount operator -(KnowledgeAmount other) =>
      KnowledgeAmount._(scaled - other.scaled);

  /// True when the value is below zero.
  bool get isNegative => scaled.isNegative;

  /// True when the value is exactly zero.
  bool get isZero => scaled == BigInt.zero;

  /// True when the value is strictly positive.
  bool get isPositive => scaled > BigInt.zero;

  /// Multiplies by a whole number [factor].
  KnowledgeAmount multiplyInt(int factor) =>
      KnowledgeAmount._(scaled * BigInt.from(factor));

  /// Formats with two decimals and thousands separators, e.g. `12,350.50`.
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

  /// Formats as a rounded whole number with thousands separators, e.g.
  /// `85` for `0.8500 × 100` or `3,588` for `3587.5`.
  String formatWhole() {
    final negative = scaled.isNegative;
    final magnitude = scaled.abs();
    final units = (magnitude + BigInt.from(5000)) ~/ _scale;
    final body = _group(units.toString());
    return negative ? '-$body' : body;
  }

  /// Formats with four decimals without grouping (storage form).
  String toStorageString() {
    final negative = scaled.isNegative;
    final magnitude = scaled.abs();
    final whole = magnitude ~/ _scale;
    final fraction = (magnitude % _scale).toString().padLeft(4, '0');
    return '${negative ? '-' : ''}$whole.$fraction';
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
  int compareTo(KnowledgeAmount other) => scaled.compareTo(other.scaled).sign;

  @override
  bool operator ==(Object other) =>
      other is KnowledgeAmount && other.scaled == scaled;

  @override
  int get hashCode => scaled.hashCode;

  @override
  String toString() => format();
}
