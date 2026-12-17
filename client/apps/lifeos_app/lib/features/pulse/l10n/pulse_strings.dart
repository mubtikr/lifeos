/// Feature-local bilingual copy for the Pulse Life Modules Hub (TASK-506).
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
    'كل وحدة تسجّل فيها على بعد نقرتين.',
  );

  /// Finance module title.
  String get financeTitle => _t('Finance', 'المال');

  /// Finance module subtitle.
  String get financeSubtitle =>
      _t('Wallets, cashflow & triage', 'المحافظ والتدفق المالي والمراجعة');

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
  String get knowledgeSubtitle => _t(
    'Owned books, subscriptions & search',
    'الكتب المملوكة والاشتراكات والبحث',
  );

  /// Desktop War Room entry title.
  String get warRoomTitle => _t('Strategy War Room', 'غرفة الاستراتيجية');

  /// Desktop War Room entry subtitle.
  String get warRoomSubtitle => _t(
    'Weekly review, goal tree & supervisor',
    'المراجعة الأسبوعية وشجرة الأهداف والمشرف',
  );

  /// Back affordance tooltip for module routes.
  String get back => _t('Back', 'رجوع');
}
