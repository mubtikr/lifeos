/// Exact-decimal helper for Module 3 percentages and scores (Doc 03 §4.3
/// Exact Decimal Precision Rule carried into Dart — `momentum_score` is
/// `NUMERIC(5,2)` and arrives as a decimal string like `"81.73"`, never a
/// double).
library;

import 'package:meta/meta.dart';

/// An exact fixed-point decimal scaled to hundredths (10⁻²).
@immutable
class ExactDecimal implements Comparable<ExactDecimal> {
  const ExactDecimal._(this.scaled);

  /// Builds a decimal from whole percentage points (e.g. `81` → `81.00`).
  factory ExactDecimal.fromInt(int value) =>
      ExactDecimal._(BigInt.from(value) * BigInt.from(100));

  /// Parses [raw] into hundredths, throwing [FormatException] when malformed.
  factory ExactDecimal.parse(String raw) {
    final parsed = tryParse(raw);
    if (parsed == null) {
      throw FormatException('Not an exact decimal: $raw');
    }
    return parsed;
  }

  /// Parses [raw] (optional sign, digits, optional fraction) or returns null.
  static ExactDecimal? tryParse(String? raw) {
    if (raw == null) return null;
    final text = raw.trim();
    if (text.isEmpty) return null;
    final match = RegExp(r'^([+-]?)(\d+)(?:\.(\d+))?$').firstMatch(text);
    if (match == null) return null;
    final sign = match.group(1) == '-' ? -1 : 1;
    final whole = BigInt.parse(match.group(2)!);
    final fraction = match.group(3) ?? '';
    final padded = '${fraction}00'.substring(0, 2);
    final hundredths = whole * BigInt.from(100) + BigInt.parse(padded);
    return ExactDecimal._(hundredths * BigInt.from(sign));
  }

  /// Value in hundredths.
  final BigInt scaled;

  /// Integer part truncated toward zero.
  int get wholePart => (scaled ~/ BigInt.from(100)).toInt();

  /// Whether the value is negative.
  bool get isNegative => scaled.isNegative;

  /// Converts to double for painting geometry only (never for displayed math).
  double toDouble() => scaled.toDouble() / 100;

  /// Formats with two fractional digits (`81.73`).
  String format({int fractionDigits = 2}) {
    final negative = scaled.isNegative;
    final abs = scaled.abs();
    final whole = abs ~/ BigInt.from(100);
    final frac = abs % BigInt.from(100);
    if (fractionDigits == 0) {
      return negative ? '-$whole' : '$whole';
    }
    final fracText = frac.toString().padLeft(2, '0');
    final clipped = fractionDigits == 1 ? fracText.substring(0, 1) : fracText;
    return '${negative ? '-' : ''}$whole.$clipped';
  }

  @override
  int compareTo(ExactDecimal other) => scaled.compareTo(other.scaled);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ExactDecimal && other.scaled == scaled;

  @override
  int get hashCode => scaled.hashCode;

  @override
  String toString() => format();
}
