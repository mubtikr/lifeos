import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lifeos_app/core/l10n/l10n.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  test('locale normalization maps Arabic variants to bare ar', () {
    expect(normalizedLanguageCode(const Locale('ar', 'EG')), 'ar');
    expect(normalizedLanguageCode(const Locale('ar', 'SA')), 'ar');
    expect(normalizedLanguageCode(const Locale('ar')), 'ar');
    expect(normalizedLanguageCode(const Locale('en', 'US')), 'en');
    expect(normalizedLanguageCode(const Locale('fr')), 'en');
    expect(normalizedLocale(const Locale('ar', 'EG')), const Locale('ar'));
    expect(normalizedLocale(const Locale('en', 'GB')), const Locale('en'));
  });

  test('bidi helpers wrap values in Unicode isolates', () {
    expect(ltrIsolate('EGP 10'), '\u2066EGP 10\u2069');
    expect(rtlIsolate('abc'), '\u2067abc\u2069');
    expect(autoIsolate('abc'), '\u2068abc\u2069');
    expect(bidiIsolate('abc', TextDirection.rtl), rtlIsolate('abc'));
    expect(bidiIsolate('abc', TextDirection.ltr), ltrIsolate('abc'));
    expect(ltrIsolate(''), '');
    expect(rtlIsolate(''), '');
    expect(autoIsolate(''), '');
  });

  test('numbers, percent and currency stay Western in Arabic', () {
    final en = LifeOsFormats(const Locale('en'));
    final ar = LifeOsFormats(const Locale('ar', 'EG'));
    expect(en.localeCode, 'en');
    expect(en.isArabic, isFalse);
    expect(ar.localeCode, 'ar');
    expect(ar.isArabic, isTrue);

    expect(en.number(1234567.89), '1,234,567.89');
    expect(ar.number(1234567.89), '1,234,567.89');
    expect(ar.number(1234.5, decimalDigits: 2), '1,234.50');
    expect(ar.integer(1234567), '1,234,567');
    expect(ar.percent(0.42), '42\u200e%\u200e');
    expect(ar.percent(0.125, decimalDigits: 1), contains('12.5'));
    expect(RegExp('[\u0660-\u0669]').hasMatch(ar.number(1234567.89)), isFalse);

    expect(en.currency(1234.5), 'EGP 1,234.50');
    expect(ar.currency(1234.5), '1,234.50 ج.م');
    expect(en.currency(10, code: 'USD'), 'USD 10.00');
    expect(ar.currency(10, code: 'usd'), '10.00 USD');
    expect(ar.currency(10, useSymbol: false), '10.00 EGP');
  });

  test('signed numbers and amounts keep sign order in RTL prose', () {
    final en = LifeOsFormats(const Locale('en'));
    final ar = LifeOsFormats(const Locale('ar', 'EG'));
    expect(en.signedNumber(-12.5), '−12.50');
    expect(en.signedNumber(12.5), '12.50');
    expect(en.signedNumber(12.5, explicitPlus: true), '+12.50');
    expect(en.signedNumber(0, explicitPlus: true), '0.00');
    expect(en.signedAmount(-12.5), '\u2066−EGP 12.50\u2069');
    expect(en.signedAmount(12.5), '\u2066+EGP 12.50\u2069');
    expect(en.signedAmount(0), '\u2066EGP 0.00\u2069');
    expect(ar.signedAmount(-12.5), '\u2066−12.50 ج.م\u2069');
    expect(ar.signedAmount(12.5), '\u2066+12.50 ج.م\u2069');
  });

  test('dates and times are localized with Western digits', () {
    final en = LifeOsFormats(const Locale('en'));
    final ar = LifeOsFormats(const Locale('ar', 'EG'));
    final day = DateTime(2026, 12, 12, 17, 5);

    expect(en.date(day), 'December 12, 2026');
    expect(ar.date(day), '12 ديسمبر 2026');
    expect(en.dateWithWeekday(day), 'Sat, Dec 12');
    expect(ar.dateWithWeekday(day), 'السبت، 12 ديسمبر');
    expect(en.monthYear(day), 'December 2026');
    expect(ar.monthYear(day), 'ديسمبر 2026');
    expect(en.weekdayShort(day), 'Sat');
    expect(ar.weekdayShort(day), 'السبت');
    expect(en.time(day), contains('5:05'));
    expect(en.time(day), contains('PM'));
    expect(ar.time(day), '5:05 م');
    expect(en.time24(day), '17:05');
    expect(ar.time24(day), '17:05');
    expect(ar.dateTime(day), contains('12 ديسمبر 2026'));
    expect(ar.dateTime(day), contains('5:05 م'));
    expect(
      ar.timeRange(day, day.add(const Duration(hours: 2))),
      '\u20665:05 م – 7:05 م\u2069',
    );
  });

  test('relative dates resolve today, yesterday, tomorrow and dates', () {
    final en = LifeOsFormats(const Locale('en'));
    final ar = LifeOsFormats(const Locale('ar', 'EG'));
    final now = DateTime(2026, 12, 12, 12);

    expect(en.relativeDate(DateTime(2026, 12, 12, 1), now: now), 'Today');
    expect(en.relativeDate(DateTime(2026, 12, 11, 23), now: now), 'Yesterday');
    expect(en.relativeDate(DateTime(2026, 12, 13, 8), now: now), 'Tomorrow');
    expect(
      en.relativeDate(DateTime(2026, 12, 10), now: now),
      'December 10, 2026',
    );
    expect(ar.relativeDate(DateTime(2026, 12, 12, 1), now: now), 'اليوم');
    expect(ar.relativeDate(DateTime(2026, 12, 11, 23), now: now), 'أمس');
    expect(ar.relativeDate(DateTime(2026, 12, 13, 8), now: now), 'غدًا');
    expect(
      ar.relativeDate(DateTime(2026, 12, 10), now: now),
      '10 ديسمبر 2026',
    );
  });

  test('duration pluralizes with Arabic six-category ICU rules', () {
    final en = LifeOsFormats(const Locale('en'));
    final ar = LifeOsFormats(const Locale('ar', 'EG'));

    expect(ar.duration(const Duration(minutes: 0)), '0 دقيقة');
    expect(ar.duration(const Duration(minutes: 1)), 'دقيقة واحدة');
    expect(ar.duration(const Duration(minutes: 2)), 'دقيقتان');
    expect(ar.duration(const Duration(minutes: 3)), '3 دقائق');
    expect(ar.duration(const Duration(minutes: 10)), '10 دقائق');
    expect(ar.l10n.durationMinutes(11), '11 دقيقة');
    expect(ar.l10n.durationMinutes(100), '100 دقيقة');
    expect(
      ar.duration(const Duration(minutes: 100)),
      'ساعة واحدة و40 دقيقة',
    );
    expect(ar.duration(const Duration(hours: 1)), 'ساعة واحدة');
    expect(ar.duration(const Duration(hours: 2)), 'ساعتان');
    expect(ar.duration(const Duration(hours: 5)), '5 ساعات');
    expect(ar.duration(const Duration(hours: 11)), '11 ساعة');
    expect(ar.l10n.durationHours(100), '100 ساعة');
    expect(
      ar.duration(const Duration(hours: 6, minutes: 20)),
      '6 ساعات و20 دقيقة',
    );
    expect(
      ar.duration(const Duration(hours: 5, minutes: 3)),
      '5 ساعات و3 دقائق',
    );

    expect(en.duration(const Duration(minutes: 0)), '0 minutes');
    expect(en.duration(const Duration(minutes: 1)), '1 minute');
    expect(en.duration(const Duration(minutes: 3)), '3 minutes');
    expect(en.duration(const Duration(hours: 1)), '1 hour');
    expect(
      en.duration(const Duration(hours: 6, minutes: 20)),
      '6 hours 20 minutes',
    );
    expect(en.duration(const Duration(minutes: -5)), '0 minutes');
    expect(ar.duration(const Duration(minutes: -5)), '0 دقيقة');
  });

  test('joinList uses locale punctuation and conjunctions', () {
    final en = LifeOsFormats(const Locale('en'));
    final ar = LifeOsFormats(const Locale('ar', 'EG'));

    expect(en.joinList(const <String>[]), '');
    expect(en.joinList(const <String>['a']), 'a');
    expect(en.joinList(const <String>['a', 'b']), 'a and b');
    expect(en.joinList(const <String>['a', 'b', 'c']), 'a, b and c');
    expect(ar.joinList(const <String>[]), '');
    expect(ar.joinList(const <String>['أ']), 'أ');
    expect(ar.joinList(const <String>['أ', 'ب']), 'أ وب');
    expect(ar.joinList(const <String>['أ', 'ب', 'ج']), 'أ، ب وج');
  });

  testWidgets('LifeOsFormats.of and l10nFor follow the active locale', (
    tester,
  ) async {
    var resolved = <String>[];
    var arabicInvalid = '';
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar', 'EG'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            final formats = LifeOsFormats.of(context);
            resolved = [formats.localeCode, formats.isArabic.toString()];
            arabicInvalid = l10nFor(context).authEmailInvalid;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(resolved, ['ar', 'true']);
    expect(arabicInvalid, 'أدخل بريداً إلكترونياً صالحاً.');
  });
}
