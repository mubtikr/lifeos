/// Feature-local bilingual copy for the Pulse Life Modules Hub (TASK-506,
/// T-W1-02, T-P6-04).
///
/// Kept inside `features/pulse/` so the shared `lib/l10n/*.arb` files stay
/// untouched (same convention as `FutureSelfStrings`, `FinanceStrings`, Doc 01
/// §8-11).
library;

import 'package:material_ui/material_ui.dart';

/// Exact Pulse hub and module-route copy in both supported languages.
class PulseStrings {
  const PulseStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory PulseStrings.of(BuildContext context) =>
      PulseStrings._(Localizations.localeOf(context).languageCode == 'ar');

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Hub title.
  String get hubTitle => _t('Life Modules', 'وحدات الحياة');

  /// Hub subtitle.
  String get hubSubtitle => _t(
    'Every module you record into, two taps away.',
    'كل وحداتك الحياتية في مكان واحد، على بُعد نقرتين.',
  );

  /// Finance module title.
  String get financeTitle => _t('Finance', 'المال');

  /// Finance module subtitle.
  String get financeSubtitle => _t(
    'Wallets, cashflow & triage',
    'المحافظ والتدفّق المالي والمصاريف المعلّقة',
  );

  /// Health & Habits module title.
  String get healthTitle => _t('Health & Habits', 'الصحة والعادات');

  /// Health & Habits module subtitle.
  String get healthSubtitle =>
      _t('Habits, readiness & labs', 'العادات والجاهزية والتحاليل');

  /// Deen & Relations module title.
  String get deenTitle => _t('Deen & Relations', 'الدين والصلة');

  /// Deen & Relations module subtitle.
  String get deenSubtitle =>
      _t('Prayer, adhkar & family cadence', 'الصلاة والأذكار والتواصل الأسري');

  /// Knowledge Library module title.
  String get knowledgeTitle => _t('Knowledge Library', 'المكتبة المعرفية');

  /// Knowledge Library module subtitle.
  String get knowledgeSubtitle =>
      _t('Owned books, subscriptions & search', 'مكتبتك واشتراكاتك والبحث');

  /// Desktop War Room entry title.
  String get warRoomTitle => _t('Strategy War Room', 'غرفة الاستراتيجية');

  /// Desktop War Room entry subtitle.
  String get warRoomSubtitle => _t(
    'Weekly review, goal tree & supervisor',
    'مراجعتك الأسبوعية وشجرة أهدافك ومساعدك الذكي',
  );

  /// Back affordance tooltip for module routes.
  String get back => _t('Back', 'رجوع');

  /// Shortcuts wizard route title.
  String get shortcutsTitle => _t('Shortcuts setup', 'إعداد الاختصارات');

  /// Shortcuts wizard route subtitle.
  String get shortcutsSubtitle => _t(
    'Apple Shortcuts and calendar automations',
    'اختصارات Apple وأتمتة التقويم',
  );

  // ------------------------------------------------------ Living statuses

  /// Deen next prayer status ("Asr · 15:42" / "العصر 15:42").
  String nextPrayerStatus(String prayer, String clock) =>
      _t('Next: $prayer · $clock', 'الصلاة القادمة: $prayer · $clock');

  /// War Room pending proposals status.
  String pendingProposals(int count) {
    if (isArabic) {
      if (count == 1) return 'اقتراح واحد بانتظار قرارك';
      if (count == 2) return 'اقتراحان بانتظار قرارك';
      if (count <= 10) return '$count اقتراحات بانتظار قرارك';
      return '$count اقتراحًا بانتظار قرارك';
    }
    return count == 1
        ? '1 proposal waiting for you'
        : '$count proposals waiting for you';
  }

  /// Living-tile status dot semantics prefix.
  String get statusLabel => _t('Status', 'الحالة');

  // ------------------------------------------------------------ More rows

  /// "More" section heading.
  String get moreTitle => _t('More', 'المزيد');

  /// Settings utility row.
  String get moreSettings => _t('Settings', 'الإعدادات');

  /// Settings row caption.
  String get moreSettingsSubtitle => _t(
    'Appearance, language, account & data',
    'المظهر واللغة والحساب والبيانات',
  );

  /// AI Memory utility row.
  String get moreMemory => _t('AI Memory', 'ذاكرة الذكاء');

  /// AI Memory row caption.
  String get moreMemorySubtitle => _t(
    'Facts LifeOS remembers about you',
    'الحقائق التي يتذكّرها LifeOS عنك',
  );

  /// Devices & Pairing utility row.
  String get moreDevices => _t('Devices & Pairing', 'الأجهزة والربط');

  /// Devices row caption on phones.
  String get moreDevicesScanSubtitle => _t(
    'Pair a Mac by scanning a code',
    'اربط جهاز Mac بمسح رمز',
  );

  /// Devices row caption on desktop.
  String get moreDevicesManageSubtitle => _t(
    'Manage paired devices in Settings',
    'إدارة الأجهزة المرتبطة من الإعدادات',
  );

  /// Shortcuts setup utility row caption.
  String get moreShortcutsSubtitle => _t(
    'Siri, Shortcuts and calendar automations',
    'Siri والاختصارات وأتمتة التقويم',
  );

  /// Grace / Rest Mode utility row.
  String get moreGrace => _t('Grace / Rest Mode', 'وضع الراحة والتعافي');

  /// Grace row caption (status lives in Settings).
  String get moreGraceSubtitle => _t(
    'Manage your rest mode in Settings',
    'أدِر وضع الراحة من الإعدادات',
  );

  /// Help & About utility row.
  String get moreHelp => _t('Help & About', 'المساعدة وحول التطبيق');

  /// Help row caption.
  String get moreHelpSubtitle => _t(
    'App info, version and support',
    'معلومات التطبيق والإصدار والدعم',
  );

  // ------------------------------------------------------------- About

  /// About dialog body.
  String get aboutBody => _t(
    'A calm daily cockpit for your goals, health, faith and knowledge.',
    'مساحة يومية هادئة لأهدافك وصحتك ودينك ومعرفتك.',
  );

  /// About dialog legal line.
  String get aboutLegalese => _t(
    'Private by design. Your data stays yours.',
    'الخصوصية أساس التصميم، وبياناتك تبقى ملكك.',
  );

  /// Close label.
  String get close => _t('Close', 'إغلاق');
}
