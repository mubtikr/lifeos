/// Feature-local bilingual copy for the Temporal Horizon card and city picker
/// (T-W4-02, T-P6-07).
///
/// Kept inside `lib/features/spiritual/` so the shared `lib/l10n/*.arb` files
/// stay untouched — same convention as `focus_shield_strings.dart`.
library;

import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';
import 'package:material_ui/material_ui.dart';

/// Exact prayer horizon copy in both supported languages.
class PrayerStrings {
  const PrayerStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory PrayerStrings.of(BuildContext context) =>
      PrayerStrings._(Localizations.localeOf(context).languageCode == 'ar');

  /// Explicit locale constructor for tests and non-widget callers.
  const PrayerStrings.forLanguage({required this.isArabic});

  /// Whether Arabic copy (and Arabic-Indic digits) is active.
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Converts Western digits to Arabic-Indic digits when Arabic is active.
  String localizeDigits(String input) {
    if (!isArabic) return input;
    const western = '0123456789';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final index = western.indexOf(char);
      buffer.write(index == -1 ? char : arabic[index]);
    }
    return buffer.toString();
  }

  /// Localized 24-hour clock (`HH:mm`) with locale-appropriate digits.
  String formatClock(DateTime at) {
    final hour = at.hour.toString().padLeft(2, '0');
    final minute = at.minute.toString().padLeft(2, '0');
    return localizeDigits('$hour:$minute');
  }

  /// Compact remaining duration (`1h 42m` / `١ س ٤٢ د`), rounded up to the
  /// next minute so the countdown never shows zero while time remains.
  String formatCountdown(Duration remaining) {
    final safe = remaining.isNegative ? Duration.zero : remaining;
    final totalMinutes = (safe.inSeconds + 59) ~/ 60;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    if (isArabic) {
      if (hours > 0) {
        return '${localizeDigits('$hours')} س ${localizeDigits('$minutes')} د';
      }
      return '${localizeDigits('$totalMinutes')} د';
    }
    if (hours > 0) return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
    return '${totalMinutes}m';
  }

  /// Next-prayer countdown line ("Next · Asr in 1h 42m").
  String nextPrayerLine(String name, Duration remaining) => _t(
    'Next · $name in ${formatCountdown(remaining)}',
    'التالية · $name بعد ${formatCountdown(remaining)}',
  );

  /// Shown when a prayer time has just arrived.
  String prayerNow(String name) => _t('$name is now', 'حان وقت $name');

  /// Toggle revealing today's full prayer schedule.
  String get showSchedule => _t("Today's prayer times", 'مواقيت الصلاة اليوم');

  /// Toggle hiding today's full prayer schedule.
  String get hideSchedule => _t('Hide prayer times', 'إخفاء مواقيت الصلاة');

  /// Schedule status: the next prayer.
  String get statusNext => _t('Next', 'التالية');

  /// Schedule status: a later prayer today.
  String get statusUpcoming => _t('Upcoming', 'قادمة');

  /// Schedule status: a prayer whose time has passed.
  String get statusPassed => _t('Passed', 'فاتت');

  /// Semantics label for one schedule row.
  String scheduleRowSemantics(String name, String time, String status) =>
      _t('$name, $time, $status', '$name، $time، $status');

  /// Sleeping boundary label on the schedule.
  String get sleepLabel => _t('Sleep', 'النوم');

  /// Accessibility label for the expandable schedule toggle.
  String scheduleToggleSemantics(bool expanded) =>
      expanded ? hideSchedule : showSchedule;

  // ------------------------------------------------------------- City picker

  /// Search field hint.
  String get searchCitiesHint => _t('Search cities', 'ابحث عن مدينة');

  /// Marker for the currently selected city.
  String get currentCity => _t('Current', 'الحالية');

  /// City picker cancel action.
  String get cancel => _t('Cancel', 'إلغاء');

  /// No city matches the search query.
  String get noCityMatches =>
      _t('No cities match your search.', 'لا توجد مدن تطابق بحثك.');

  /// City selection failure copy.
  String get citySaveFailed => _t(
    "Couldn't save that city. Try again.",
    'تعذّر حفظ المدينة. حاول مجددًا.',
  );

  /// Calculation method section title.
  String get methodTitle => _t('Calculation method', 'طريقة الحساب');

  /// Human label for a prayer calculation standard.
  String methodLabel(PrayerMethod method) => switch (method) {
    PrayerMethod.egyptian => _t(
      'Egyptian General Authority',
      'الهيئة المصرية العامة للمساحة',
    ),
    PrayerMethod.isna => _t('ISNA — North America', 'ISNA — أمريكا الشمالية'),
    PrayerMethod.mwl => _t(
      'Muslim World League',
      'رابطة العالم الإسلامي',
    ),
    PrayerMethod.ummAlQura => _t('Umm al-Qura', 'أم القرى'),
  };

  /// Transparent location-sharing note in the picker.
  String get locationConsentNote => _t(
    'Your city stays on this device unless you allow prayer pauses in '
        'Settings.',
    'تبقى مدينتك على هذا الجهاز إلا إذا سمحت بإيقاف الصلاة من الإعدادات.',
  );

  /// Method change failure copy.
  String get methodSaveFailed => _t(
    "Couldn't save that method. Try again.",
    'تعذّر حفظ طريقة الحساب. حاول مجددًا.',
  );
}
