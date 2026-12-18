/// Feature-local bilingual copy for the Menu Bar Popover (EN/AR).
///
/// Kept inside `lib/features/macos_menubar/` so the TASK-106 Allowed PR
/// Scope stays exact (the shared `lib/l10n/*.arb` files belong to other
/// tasks); the popover renders the same English and Arabic copy the rest of
/// the app ships (Doc 01 §8-11).
library;

import 'package:material_ui/material_ui.dart';

/// Exact popover copy in both supported languages.
class MenubarStrings {
  const MenubarStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory MenubarStrings.of(BuildContext context) =>
      MenubarStrings._(Localizations.localeOf(context).languageCode == 'ar');

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Popover heading.
  String get title => _t('Focus', 'التركيز');

  /// Empty state title (no Highlight locked today).
  String get emptyTitle => _t("Plan today's Highlight", 'خطّط إنجاز اليوم');

  /// Empty state guidance.
  String get emptyMessage => _t(
    'Pick one 60–90 minute mission to anchor the day.',
    'اختر مهمة واحدة من 60–90 دقيقة ترتكز عليها يومك.',
  );

  /// Empty state CTA.
  String get emptyCta => _t("Plan today's Highlight", 'خطّط إنجاز اليوم');

  /// Label above the Highlight title.
  String get highlightLabel => _t("Today's Highlight", 'إنجاز اليوم');

  /// Laser running label (live elapsed minutes appended by the widget).
  String laserActive(int minutes) =>
      _t('Laser Mode · ${minutes}m', 'وضع الليزر · $minutesد');

  /// Laser idle label.
  String get laserIdle => _t('Laser Mode is off', 'وضع الليزر متوقف');

  /// Primary CTA while idle.
  String get startLaser => _t('Start Laser', 'بدء الليزر');

  /// Primary CTA while active.
  String get pauseLaser => _t('Pause Laser', 'إيقاف الليزر مؤقتًا');

  /// Breakdown heading.
  String get breakdownTitle => _t('Focus today', 'تركيز اليوم');

  /// Deep Work bucket.
  String get deepWork => _t('Deep Work', 'عمل عميق');

  /// Work Maintenance bucket.
  String get workMaintenance => _t('Work Maintenance', 'صيانة العمل');

  /// Drift bucket.
  String get drift => _t('Drift', 'تشتّت');

  /// Minutes formatting for a bucket.
  String minutes(int value) => _t('${value}m', '$valueد');

  /// Quick-capture heading.
  String get quickCaptureTitle => _t('Quick capture', 'التقاط سريع');

  /// Global hotkey hint.
  String get hotkeyHint => '⌘⇧Space';

  /// Screen-reader label for the global hotkey hint glyphs.
  String get hotkeyHintSemantics => _t(
    'Global quick capture shortcut: Command Shift Space',
    'اختصار الالتقاط السريع: Command Shift Space',
  );

  /// Expense capture row.
  String get captureExpense => _t('Expense', 'مصروف');

  /// Task capture row.
  String get captureTask => _t('Task', 'مهمة');

  /// Idea capture row.
  String get captureIdea => _t('Idea', 'فكرة');

  /// Book quote capture row.
  String get captureBookQuote => _t('Book Quote', 'اقتباس كتاب');

  /// Reason shown on rows whose module has not shipped yet.
  String get comingSoon => _t('Arrives with its module', 'يصل مع وحدته');

  /// Distraction blocker heading.
  String get blockerTitle => _t('Distraction Blocker', 'حاجب المشتّتات');

  /// Reason shown while macOS shielding is not built yet.
  String get blockerReason =>
      _t('Arrives with macOS Shielding', 'يصل مع حماية macOS');

  /// Offline banner copy with the pending buffer count.
  String offlinePending(int pending) => _t(
    'Offline — buffering locally, $pending sessions pending',
    'غير متصل — يتم التخزين محليًا، $pending جلسات بانتظار المزامنة',
  );

  /// Offline explanatory line.
  String get offlineBody => _t(
    'Sessions sync automatically when the network returns.',
    'تُزامَن الجلسات تلقائيًا عند عودة الشبكة.',
  );

  /// Error title.
  String get errorTitle => _t('Something went wrong', 'حدث خطأ ما');

  /// Error message.
  String get errorMessage => _t(
    "Couldn't load your focus breakdown.",
    'تعذّر تحميل تفصيل تركيزك.',
  );

  /// Retry action label.
  String get retry => _t('Retry', 'إعادة المحاولة');

  /// Periodic refresh note.
  String get refreshingNote => _t('Updates every minute', 'يتحدّث كل دقيقة');
}
