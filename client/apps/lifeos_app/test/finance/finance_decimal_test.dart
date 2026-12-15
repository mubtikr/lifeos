import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';

void main() {
  group('ExactDecimal.parse', () {
    test('parses integer, fraction, grouping and sign forms', () {
      expect(ExactDecimal.parse('185.00').format(), '185.00');
      expect(ExactDecimal.parse('1,120').format(), '1,120.00');
      expect(ExactDecimal.parse('12350.5').format(), '12,350.50');
      expect(ExactDecimal.parse('-3.25').format(), '-3.25');
      expect(ExactDecimal.parse('0').format(), '0.00');
    });

    test('normalises Arabic-Indic digits and decimal separator', () {
      expect(ExactDecimal.parse('٤٥٠٫٠٠').format(), '450.00');
      expect(ExactDecimal.parse('١٢٣٤').format(), '1,234.00');
    });

    test('rounds half-up to two display decimals', () {
      expect(ExactDecimal.parse('10.005').format(), '10.01');
      expect(ExactDecimal.parse('10.004').format(), '10.00');
    });

    test('rejects malformed input', () {
      expect(() => ExactDecimal.parse(''), throwsFormatException);
      expect(() => ExactDecimal.parse('abc'), throwsFormatException);
      expect(() => ExactDecimal.parse('1.2.3'), throwsFormatException);
      expect(ExactDecimal.tryParse('oops'), isNull);
      expect(ExactDecimal.tryParse(null), isNull);
    });
  });

  group('ExactDecimal arithmetic', () {
    test('adds and subtracts without floating point drift', () {
      final a = ExactDecimal.parse('0.10');
      final b = ExactDecimal.parse('0.20');
      expect((a + b).format(), '0.30');
      expect((b - a).format(), '0.10');
      expect(a.isPositive, isTrue);
      expect(a.isZero, isFalse);
      expect((-a).isNegative, isTrue);
    });

    test('divides with half-up rounding and rejects non-positive divisors', () {
      expect(ExactDecimal.parse('100.00').divideInt(3).format(), '33.33');
      expect(ExactDecimal.parse('10.00').divideInt(4).format(), '2.50');
      expect(
        () => ExactDecimal.parse('1').divideInt(0),
        throwsArgumentError,
      );
    });

    test('quotientTenths truncates to one decimal', () {
      final months = ExactDecimal.parse('12000')
          .quotientTenths(ExactDecimal.parse('1260.00'));
      expect(ExactDecimal.formatTenths(months), '9.5');
    });

    test('storage string round-trips four decimals', () {
      final value = ExactDecimal.parse('12.3456');
      expect(value.toStorageString(), '12.3456');
      expect(ExactDecimal.parse(value.toStorageString()), value);
    });

    test('compares exactly', () {
      expect(
        ExactDecimal.parse('1.00').compareTo(ExactDecimal.parse('1.01')),
        -1,
      );
      expect(
        ExactDecimal.parse('1.01') == ExactDecimal.parse('1.0100'),
        isTrue,
      );
    });
  });
}
