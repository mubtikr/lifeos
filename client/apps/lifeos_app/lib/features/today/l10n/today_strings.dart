/// Bilingual copy for Today Home, Quick Capture and the Chapter-1 Arabic
/// rewrite (T-W1-01, T-P6-04).
///
/// Compatibility wrapper: call sites keep using [TodayStrings.of]; the
/// strings themselves live in `lib/l10n/app_en.arb` / `app_ar.arb`.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Today copy in both supported languages, with time-aware greetings
/// and bidi-isolated clock labels for Arabic.
class TodayStrings {
  const TodayStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory TodayStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return TodayStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  // ------------------------------------------------------------- Greeting

  /// Time-aware greeting for [now].
  String greeting(DateTime now) {
    if (now.hour < 12) return _l10n.todayHomeGreetingMorning;
    if (now.hour < 17) return _l10n.todayHomeGreetingAfternoon;
    return _l10n.todayHomeGreetingEvening;
  }

  /// Calm date line under the greeting (weekday, day month year).
  String dateLine(DateTime now) {
    const enWeekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const arWeekdays = [
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    const enMonths = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const arMonths = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    final weekday = now.weekday - 1;
    final month = now.month - 1;
    if (isArabic) {
      return '${arWeekdays[weekday]}، ${now.day} '
          '${arMonths[month]} ${now.year}';
    }
    return '${enWeekdays[weekday]}, ${now.day} ${enMonths[month]} ${now.year}';
  }

  // --------------------------------------------------------------- Today

  /// Hero label.
  String get todayHighlight => _l10n.todayHomeHeroLabel;

  /// Empty hero guidance.
  String get heroEmptyMessage => _l10n.todayHomeHeroEmptyMessage;

  /// Hero primary CTA when no Highlight is locked.
  String get heroPlanToday => _l10n.todayHomeHeroPlanToday;

  /// Hero primary CTA when a Highlight is locked.
  String get enterLaserMode => _l10n.todayHomeEnterLaserMode;

  /// Hero progress caption.
  String get heroProgressLabel => _l10n.todayHomeHeroProgressLabel;

  /// Category chip labels (same wording as the Morning ritual).
  String categoryLabel(String wire) {
    return switch (wire) {
      'urgency' => _l10n.todayHomeCategoryUrgency,
      'joy' => _l10n.todayHomeCategoryJoy,
      _ => _l10n.todayHomeCategorySatisfaction,
    };
  }

  /// Quiet secondary action opening the full Evening Shutdown flow.
  String get closeDay => _l10n.todayHomeCloseDay;

  /// Next Up section title.
  String get nextUp => _l10n.todayHomeNextUp;

  /// Calm empty Next Up copy (never duplicates the primary Plan today CTA).
  String get nothingScheduled => _l10n.todayHomeNothingScheduled;

  /// Collapsible triage banner header.
  String get triageBannerTitle => _l10n.todayHomeTriageBannerTitle;

  /// Open the full triage sheet / finance deep view.
  String get triageOpenAll => _l10n.todayHomeTriageOpenAll;

  /// Card 4 pills heading.
  String get pillsTitle => _l10n.todayHomePillsTitle;

  /// Prayers anchor chip semantics prefix.
  String prayerAnchorLabel(String prayer, String clock) {
    final isolated = isArabic ? bidiIsolate(clock) : clock;
    return _l10n.todayHomePrayerAnchor(prayer, isolated);
  }

  /// Offline saved-day banner.
  String get todayOfflineNote => _l10n.todayHomeOfflineNote;

  /// Contextual error title.
  String get errorTitle => _l10n.todayHomeErrorTitle;

  /// Contextual error message.
  String get errorMessage => _l10n.todayHomeErrorMessage;

  /// Retry label.
  String get retry => _l10n.todayHomeRetry;

  /// Settings tooltip.
  String get settingsTitle => _l10n.todayHomeSettings;

  // -------------------------------------------------------- Quick capture

  /// Sheet title / FAB tooltip.
  String get quickCaptureTitle => _l10n.todayHomeQuickCaptureTitle;

  /// Memory capture action.
  String get quickCaptureMemory => _l10n.todayHomeQuickCaptureMemory;

  /// Expense capture action (live manual-entry sheet).
  String get quickCaptureExpense => _l10n.todayHomeQuickCaptureExpense;

  /// Laser capture action.
  String get quickCaptureLaser => _l10n.todayHomeQuickCaptureLaser;

  /// Voice note action.
  String get quickCaptureVoice => _l10n.todayHomeQuickCaptureVoice;

  /// Disabled-row subtitle.
  String get quickCaptureComingSoon => _l10n.todayHomeQuickCaptureComingSoon;

  // ----------------------------------------------------------- Prayer pill

  /// Localized prayer name for the snapshot key.
  String prayerName(String key) => switch (key) {
    'fajr' => _l10n.todayHomePrayerFajr,
    'dhuhr' => _l10n.todayHomePrayerDhuhr,
    'asr' => _l10n.todayHomePrayerAsr,
    'maghrib' => _l10n.todayHomePrayerMaghrib,
    _ => _l10n.todayHomePrayerIsha,
  };
}

/// Formats a wall-clock `HH:mm` value in an LTR isolate for RTL layouts.
String bidiClock(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '\u2066${two(value.hour)}:${two(value.minute)}\u2069';
}

/// Wraps any clock range so RTL Arabic keeps start–end visual order.
String bidiIsolate(String text) => '\u2066$text\u2069';
