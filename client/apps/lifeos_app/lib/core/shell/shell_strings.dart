/// Feature-local bilingual copy for the global shell (T-P7-04).
///
/// Kept inside `core/shell/` following the feature-local bilingual string
/// convention (`PulseStrings`, `WarRoomStrings`): every shell label ships in
/// English and Arabic in the same file, so the sidebar, command palette and
/// toolbar never fall back to English mid-locale.
library;

import 'package:material_ui/material_ui.dart';

/// Exact global-shell copy in both supported languages.
class ShellStrings {
  const ShellStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory ShellStrings.of(BuildContext context) =>
      ShellStrings._(Localizations.localeOf(context).languageCode == 'ar');

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Product name shown at the top of the sidebar (brand — never translated).
  String get appTitle => 'LifeOS';

  /// Destination: Today tab.
  String get today => _t('Today', 'اليوم');

  /// Destination: Horizon tab.
  String get horizon => _t('Horizon', 'الأفق');

  /// Destination: Pulse tab.
  String get pulse => _t('Pulse', 'النبض');

  /// Destination: Future Self tab.
  String get futureSelf => _t('Future Self', 'ذاتك المستقبلية');

  /// Destination: Settings.
  String get settings => _t('Settings', 'الإعدادات');

  /// Sidebar section: daily flow destinations.
  String get groupDaily => _t('Daily', 'اليومي');

  /// Sidebar section: life modules.
  String get groupLife => _t('Life', 'الحياة');

  /// Sidebar section: strategy surfaces.
  String get groupStrategy => _t('Strategy', 'الاستراتيجية');

  /// Sidebar section: app system surfaces.
  String get groupSystem => _t('System', 'النظام');

  /// Sidebar destination: Finance module.
  String get finance => _t('Finance', 'المال');

  /// Sidebar destination: Health & Habits module.
  String get health => _t('Health & Habits', 'الصحة والعادات');

  /// Sidebar destination: Deen & Relations module.
  String get deen => _t('Deen & Relations', 'الدين والصلة');

  /// Sidebar destination: Knowledge Library module.
  String get knowledge => _t('Knowledge', 'المعرفة');

  /// Sidebar destination: Strategy War Room.
  String get warRoom => _t('War Room', 'غرفة الاستراتيجية');

  /// Sidebar destination: Memory inspector.
  String get memory => _t('Memory', 'الذاكرة');

  /// Sidebar action: sign out of this device.
  String get signOut => _t('Sign out', 'تسجيل الخروج');

  /// Sidebar semantics label.
  String get sidebarLabel => _t('Main navigation', 'التنقل الرئيسي');

  /// Semantics label for an expanded section header.
  String collapseSection(String title) =>
      _t('Collapse $title section', 'طيّ قسم $title');

  /// Semantics label for a collapsed section header.
  String expandSection(String title) =>
      _t('Expand $title section', 'توسيع قسم $title');

  /// Toolbar button: open the global command palette.
  String get commandPalette => _t('Command palette', 'لوحة الأوامر');

  /// Command palette search hint.
  String get paletteHint => _t(
    'Search destinations and actions',
    'ابحث في الوجهات والإجراءات',
  );

  /// Command palette empty result copy.
  String get paletteEmpty =>
      _t('No matching destination', 'لا توجد وجهة مطابقة');

  /// Command palette group: navigation.
  String get paletteNavigation => _t('Go to', 'الانتقال إلى');

  /// Command palette group: actions.
  String get paletteActions => _t('Actions', 'الإجراءات');

  /// Command palette entry: open Quick Capture.
  String get quickCaptureAction => _t('Quick capture', 'التقاط سريع');

  /// Toolbar: open Settings.
  String get openSettings => _t('Open settings', 'فتح الإعدادات');

  /// Sign-out failure snack message.
  String get signOutFailed => _t(
    "We couldn't sign you out. Try again.",
    'تعذّر تسجيل خروجك. حاول مرة أخرى.',
  );
}
