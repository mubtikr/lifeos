/// Feature-local bilingual copy for the Temporal Horizon card and city picker
/// (T-W4-02, T-P6-07).
///
/// Copy lives in the shared ARB catalogues (`lib/l10n/app_en.arb` and
/// `app_ar.arb`); this class is a thin wrapper over [AppLocalizations].
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact prayer horizon copy in both supported languages.
class PrayerStrings {
  const PrayerStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory PrayerStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return PrayerStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  /// Explicit locale constructor for tests and non-widget callers.
  factory PrayerStrings.forLanguage({required bool isArabic}) {
    final locale = Locale(isArabic ? 'ar' : 'en');
    return PrayerStrings._(lookupAppLocalizations(locale), isArabic);
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy (and Arabic-Indic digits) is active.
  final bool isArabic;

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
  String nextPrayerLine(String name, Duration remaining) =>
      _l10n.prayerCopy1(name, formatCountdown(remaining));

  /// Shown when a prayer time has just arrived.
  String prayerNow(String name) => _l10n.prayerCopy2(name);

  /// Toggle revealing today's full prayer schedule.
  String get showSchedule => _l10n.prayerCopy3;

  /// Toggle hiding today's full prayer schedule.
  String get hideSchedule => _l10n.prayerCopy4;

  /// Schedule status: the next prayer.
  String get statusNext => _l10n.prayerCopy5;

  /// Schedule status: a later prayer today.
  String get statusUpcoming => _l10n.prayerCopy6;

  /// Schedule status: a prayer whose time has passed.
  String get statusPassed => _l10n.prayerCopy7;

  /// Semantics label for one schedule row.
  String scheduleRowSemantics(String name, String time, String status) =>
      _l10n.prayerCopy8(name, time, status);

  /// Sleeping boundary label on the schedule.
  String get sleepLabel => _l10n.prayerCopy9;

  /// Accessibility label for the expandable schedule toggle.
  String scheduleToggleSemantics(bool expanded) =>
      expanded ? hideSchedule : showSchedule;

  // ------------------------------------------------------------- City picker

  /// Search field hint.
  String get searchCitiesHint => _l10n.prayerCopy10;

  /// Marker for the currently selected city.
  String get currentCity => _l10n.prayerCopy11;

  /// City picker cancel action.
  String get cancel => _l10n.prayerCopy12;

  /// No city matches the search query.
  String get noCityMatches => _l10n.prayerCopy13;

  /// City selection failure copy.
  String get citySaveFailed => _l10n.prayerCopy14;

  /// Calculation method section title.
  String get methodTitle => _l10n.prayerCopy15;

  /// Human label for a prayer calculation standard.
  String methodLabel(PrayerMethod method) => switch (method) {
    PrayerMethod.egyptian => _l10n.prayerCopy16,
    PrayerMethod.isna => _l10n.prayerCopy17,
    PrayerMethod.mwl => _l10n.prayerCopy18,
    PrayerMethod.ummAlQura => _l10n.prayerCopy19,
  };

  /// Transparent location-sharing note in the picker.
  String get locationConsentNote => _l10n.prayerCopy20;

  /// Method change failure copy.
  String get methodSaveFailed => _l10n.prayerCopy21;
}
