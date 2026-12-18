/// Feature-local bilingual copy for Today Home, Quick Capture and the
/// Chapter-1 Arabic rewrite (T-W1-01, T-P6-04).
///
/// Kept inside `features/today/` so the shared `lib/l10n/*.arb` files stay
/// untouched (same convention as `SupervisorStrings`, Doc 01 §8-11).
library;

import 'package:material_ui/material_ui.dart';

/// Exact Today copy in both supported languages, with time-aware greetings
/// and bidi-isolated clock labels for Arabic.
class TodayStrings {
  const TodayStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory TodayStrings.of(BuildContext context) => TodayStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ------------------------------------------------------------- Greeting

  /// Time-aware greeting for [now].
  String greeting(DateTime now) {
    if (now.hour < 12) return _t('Good morning', 'صباح الخير');
    if (now.hour < 17) return _t('Good afternoon', 'مساء الخير');
    return _t('Good evening', 'مساء الخير');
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
  String get todayHighlight => _t("Today's Highlight", 'إنجاز اليوم');

  /// Empty hero guidance.
  String get heroEmptyMessage => _t(
    'Your day is open. Choose one thing worth 60–90 minutes.',
    'يومك مفتوح. اختر إنجازًا واحدًا يستحق 60–90 دقيقة.',
  );

  /// Hero primary CTA when no Highlight is locked.
  String get heroPlanToday => _t('Plan today', 'خطّط ليومك');

  /// Hero primary CTA when a Highlight is locked.
  String get enterLaserMode => _t('Enter Laser Mode', 'ابدأ التركيز');

  /// Hero progress caption.
  String get heroProgressLabel => _t('Highlight window', 'وقت إنجاز اليوم');

  /// Category chip labels (same wording as the Morning ritual).
  String categoryLabel(String wire) {
    final category = switch (wire) {
      'urgency' => _t('Urgency', 'إلحاح'),
      'joy' => _t('Joy', 'فرح'),
      _ => _t('Satisfaction', 'رضا'),
    };
    return category;
  }

  /// Quiet secondary action opening the full Evening Shutdown flow.
  String get closeDay => _t('Close the day', 'اختم اليوم');

  /// Next Up section title.
  String get nextUp => _t('Next up', 'التالي');

  /// Calm empty Next Up copy (never duplicates the primary Plan today CTA).
  String get nothingScheduled => _t(
    'Nothing scheduled yet — your calendar is clear.',
    'لا مواعيد بعد — يومك خالٍ.',
  );

  /// Collapsible triage banner header.
  String get triageBannerTitle => _t('Pending triage', 'بحاجة إلى مراجعتك');

  /// Open the full triage sheet / finance deep view.
  String get triageOpenAll => _t('Review all', 'راجع الكل');

  /// Card 4 pills heading.
  String get pillsTitle =>
      _t('Micro-habits & anchors', 'عادات صغيرة ومحطات يومية');

  /// Prayers anchor chip semantics prefix.
  String prayerAnchorLabel(String prayer, String clock) =>
      _t('$prayer at $clock', '$prayer في \u2066$clock\u2069');

  /// Offline saved-day banner.
  String get todayOfflineNote => _t(
    "Showing your saved day. It syncs when you're back online.",
    'لا يوجد اتصال — نعرض بياناتك المحفوظة، وسنحدّثها عند عودة الاتصال.',
  );

  /// Contextual error title.
  String get errorTitle => _t('Something went wrong.', 'تعذّر تحميل يومك.');

  /// Contextual error message.
  String get errorMessage => _t(
    "We couldn't load your day. Try again.",
    'تحقّق من اتصالك ثم أعد المحاولة.',
  );

  /// Retry label.
  String get retry => _t('Retry', 'أعد المحاولة');

  /// Settings tooltip.
  String get settingsTitle => _t('Settings', 'الإعدادات');

  // -------------------------------------------------------- Quick capture

  /// Sheet title / FAB tooltip.
  String get quickCaptureTitle => _t('Quick capture', 'إضافة سريعة');

  /// Memory capture action.
  String get quickCaptureMemory => _t('Add memory moment', 'أضف ذكرى اليوم');

  /// Expense capture action (live manual-entry sheet).
  String get quickCaptureExpense => _t('Log expense', 'سجّل مصروفًا');

  /// Laser capture action.
  String get quickCaptureLaser => _t('Start laser session', 'ابدأ جلسة تركيز');

  /// Voice note action.
  String get quickCaptureVoice => _t('Voice note', 'سجّل ملاحظة صوتية');

  /// Disabled-row subtitle.
  String get quickCaptureComingSoon => _t('Arrives with its module', 'قريبًا');

  // ----------------------------------------------------------- Prayer pill

  /// Localized prayer name for the snapshot key.
  String prayerName(String key) => switch (key) {
    'fajr' => _t('Fajr', 'الفجر'),
    'dhuhr' => _t('Dhuhr', 'الظهر'),
    'asr' => _t('Asr', 'العصر'),
    'maghrib' => _t('Maghrib', 'المغرب'),
    _ => _t('Isha', 'العشاء'),
  };
}

/// Formats a wall-clock `HH:mm` value in an LTR isolate for RTL layouts.
String bidiClock(DateTime value) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '\u2066${two(value.hour)}:${two(value.minute)}\u2069';
}

/// Wraps any clock range so RTL Arabic keeps start–end visual order.
String bidiIsolate(String text) => '\u2066$text\u2069';
