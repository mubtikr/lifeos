/// Feature-local bilingual copy for the Strategy War Room (EN/AR).
///
/// Kept inside `lib/features/war_room/` so the TASK-405 Allowed PR Scope stays
/// exact (shared ARB files belong to other tasks) — same convention as
/// `health_strings.dart` and `menubar_strings.dart` (Doc 01 §8-11).
library;

import 'package:material_ui/material_ui.dart';

/// Exact War Room copy in both supported languages.
class WarRoomStrings {
  const WarRoomStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory WarRoomStrings.of(BuildContext context) =>
      WarRoomStrings._(Localizations.localeOf(context).languageCode == 'ar');

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ------------------------------------------------------------------- Rail

  /// Screen title.
  String get title => _t('Strategy War Room', 'غرفة الاستراتيجية');

  /// Left rail item: Today.
  String get today => _t('Today', 'اليوم');

  /// Left rail item: Weekly War Room.
  String get weeklyWarRoom => _t('Weekly War Room', 'غرفة الحرب الأسبوعية');

  /// Left rail item: Memory Timeline.
  String get memoryTimeline => _t('Memory Timeline', 'الخط الزمني للذاكرة');

  /// Left rail item: ClickUp Workspaces.
  String get clickupWorkspaces =>
      _t('ClickUp Workspaces', 'مساحات عمل ClickUp');

  /// Left rail item: Finance Ledger.
  String get financeLedger => _t('Finance Ledger', 'دفتر المالية');

  /// Left rail item: Health & Habits.
  String get healthHabits => _t('Health & Habits', 'الصحة والعادات');

  /// Left rail item: Knowledge Library.
  String get knowledgeLibrary => _t('Knowledge Library', 'مكتبة المعرفة');

  /// Left rail item: Connectors & Settings.
  String get connectorsSettings =>
      _t('Connectors & Settings', 'الموصلات والإعدادات');

  /// Settings sub-row: Grace Mode.
  String get graceMode => _t('Grace Mode', 'وضع التسامح');

  /// Settings sub-row: Memory Inspector.
  String get memoryInspector => _t('Memory Inspector', 'مفتش الذاكرة');

  /// Settings sub-row: Export / Delete Account.
  String get exportDeleteAccount =>
      _t('Export / Delete Account', 'تصدير / حذف الحساب');

  // ------------------------------------------------------------ Command bar

  /// Cmd+K hint shown in the top bar.
  String get paletteHint => _t('Press ⌘K for commands', 'اضغط ⌘K للأوامر');

  /// Palette title.
  String get paletteTitle => _t('Command Palette', 'لوحة الأوامر');

  /// Palette search field hint.
  String get paletteSearchHint =>
      _t('Jump to a section or action…', 'انتقل إلى قسم أو إجراء…');

  /// Palette empty result copy.
  String get paletteEmpty => _t('No matching command', 'لا يوجد أمر مطابق');

  /// Palette dismiss hint.
  String get paletteDismissHint => _t(
    'Esc to close · ↑↓ to move · Enter to open',
    'Esc للإغلاق · ↑↓ للتنقل · Enter للفتح',
  );

  /// Palette action: open Today.
  String get actionToday => _t('Open Today timeline', 'افتح خط اليوم');

  /// Palette action: open Weekly War Room.
  String get actionWeekly =>
      _t('Open Weekly War Room', 'افتح غرفة الحرب الأسبوعية');

  /// Palette action: open Memory Timeline.
  String get actionMemory =>
      _t('Open Memory Timeline', 'افتح الخط الزمني للذاكرة');

  /// Palette action: open ClickUp Workspaces.
  String get actionClickup =>
      _t('Open ClickUp Workspaces', 'افتح مساحات عمل ClickUp');

  /// Palette action: open Finance Ledger.
  String get actionFinance => _t('Open Finance Ledger', 'افتح دفتر المالية');

  /// Palette action: open Health & Habits.
  String get actionHealth => _t('Open Health & Habits', 'افتح الصحة والعادات');

  /// Palette action: open Knowledge Library.
  String get actionKnowledge =>
      _t('Open Knowledge Library', 'افتح مكتبة المعرفة');

  /// Palette action: open Connectors & Settings.
  String get actionSettings =>
      _t('Open Connectors & Settings', 'افتح الموصلات والإعدادات');

  /// Palette action: open Memory Inspector.
  String get actionMemoryInspector =>
      _t('Open Memory Inspector', 'افتح مفتش الذاكرة');

  // ---------------------------------------------------------------- Canvas

  /// Center canvas heading: actual passive telemetry.
  String get actualHeading =>
      _t('Actual · Mac telemetry', 'الفعلي · قياس الماك');

  /// Center canvas heading: planned anchors.
  String get plannedHeading => _t('Planned · Anchors', 'المخطط · المرتكزات');

  /// Label for the Highlight anchor row.
  String get highlightLabel => _t('Highlight', 'إنجاز اليوم');

  /// Label for the prayer anchor row.
  String get prayersLabel => _t('Prayer anchors', 'مرتكزات الصلاة');

  /// Label for the focused-time metric.
  String get deepWorkLabel => _t('Deep Work', 'عمل عميق');

  /// Label for the maintenance-time metric.
  String get workMaintenanceLabel => _t('Work Maintenance', 'صيانة العمل');

  /// Label for the drift metric.
  String get driftLabel => _t('Drift', 'تشتت');

  /// Placeholder line when a day has telemetry but no planned anchors.
  String get nothingPlannedForDay =>
      _t('No Highlight or prayer logged', 'لا يوجد إنجاز أو صلاة مسجلة');

  /// Placeholder line when a day has anchors but no telemetry.
  String get noTelemetryForDay =>
      _t('No Mac telemetry captured', 'لا يوجد قياس مسجل من الماك');

  /// Unit label for minutes.
  String minutesLabel(int minutes) => _t('${minutes}m', '$minutes د');

  // ------------------------------------------------------- Five-state faces

  /// Empty title (no Highlight yet).
  String get emptyTitle => _t(
    'Your War Room wakes up with your first confirmed Highlight.',
    'تفتح غرفة الحرب مع أول إنجاز مؤكد.',
  );

  /// Empty guidance.
  String get emptyMessage => _t(
    'Lock today’s Highlight, then watch actual telemetry next to your '
        'planned anchors.',
    'ثبّت إنجاز اليوم ثم شاهد القياس الفعلي بجانب مرتكزاتك المخططة.',
  );

  /// Empty primary CTA.
  String get emptyCta => _t('Lock today’s Highlight', 'ثبّت إنجاز اليوم');

  /// Empty memory timeline title.
  String get memoryEmptyTitle =>
      _t('No memory notes yet', 'لا توجد ملاحظات ذاكرة بعد');

  /// Empty memory timeline message.
  String get memoryEmptyMessage => _t(
    'Facts you confirm and books you add will appear here.',
    'الحقائق التي تؤكدها والكتب التي تضيفها ستظهر هنا.',
  );

  /// Empty ClickUp workspaces title.
  String get clickupEmptyTitle =>
      _t('No ClickUp tasks synced', 'لا توجد مهام ClickUp متزامنة');

  /// Empty ClickUp workspaces message.
  String get clickupEmptyMessage => _t(
    'Connect a ClickUp workspace to see its tasks in the War Room.',
    'اربط مساحة عمل ClickUp لعرض مهامها في غرفة الحرب.',
  );

  /// Section error title.
  String get errorTitle =>
      _t('The War Room couldn’t load', 'تعذّر تحميل غرفة الحرب');

  /// Section error message.
  String get errorMessage => _t(
    'Give it another try — your data is safe.',
    'حاول مرة أخرى — بياناتك بأمان.',
  );

  /// Retry label.
  String get retry => _t('Retry', 'أعد المحاولة');

  /// Offline/Cached banner copy.
  String get offlineBanner => _t(
    'Offline — showing cached strategy data.',
    'غير متصل — تُعرض بيانات الاستراتيجية المخزنة.',
  );

  // ------------------------------------------------------ Min-width notice

  /// Sub-1024px guidance title.
  String get minWidthTitle => _t(
    'Widen the window to 1024px to open the Strategy War Room.',
    'وسّع النافذة إلى 1024 بكسل لفتح غرفة الاستراتيجية.',
  );

  // ------------------------------------------------------------- Inspector

  /// Inspector heading (System 2 Context Assistant).
  String get inspectorTitle =>
      _t('System 2 Context Assistant', 'مساعد السياق — النظام 2');

  /// Inspector priority-breakdown heading.
  String get priorityTitle => _t('Priority breakdown', 'تفصيل الأولويات');

  /// Inspector linked books/notes heading.
  String get linkedNotesTitle =>
      _t('Linked books & notes', 'كتب وملاحظات مرتبطة');

  /// Inspector weekly review studio heading.
  String get reviewStudioTitle =>
      _t('Weekly Strategy Review Studio', 'استوديو المراجعة الأسبوعية');

  /// Briefing label.
  String get briefingLabel => _t('Today’s briefing', 'إحاطة اليوم');

  /// No briefing copy.
  String get noBriefing =>
      _t('No briefing generated yet.', 'لم تُنشأ إحاطة بعد.');

  /// No linked notes copy.
  String get noLinkedNotes =>
      _t('No linked notes yet.', 'لا توجد ملاحظات مرتبطة بعد.');

  /// No strategy review copy.
  String get noReview => _t(
    'No strategy review yet — run your first weekly review.',
    'لا توجد مراجعة استراتيجية بعد — شغّل أول مراجعة أسبوعية.',
  );

  /// Run weekly review action.
  String get runReview => _t('Run weekly review', 'شغّل المراجعة الأسبوعية');

  /// In-flight weekly review copy.
  String get runningReview =>
      _t('Running your weekly review…', 'جارٍ تشغيل المراجعة الأسبوعية…');

  /// Calm failure copy when the review run fails.
  String get reviewFailed => _t(
    'The weekly review couldn’t run right now. Try again later.',
    'تعذّر تشغيل المراجعة الأسبوعية الآن. حاول لاحقًا.',
  );

  /// Review week label.
  String reviewWeek(String weekStart) =>
      _t('Week of $weekStart', 'أسبوع $weekStart');

  /// Cards attached to the review.
  String reviewCards(int count) =>
      _t('$count insight cards', '$count بطاقات رؤى');

  /// Inspector empty title.
  String get inspectorEmptyTitle =>
      _t('System 2 is waiting for context', 'النظام 2 بانتظار السياق');

  /// Localized prayer name.
  String prayerName(String key) => switch (key) {
    'fajr' => _t('Fajr', 'الفجر'),
    'dhuhr' => _t('Dhuhr', 'الظهر'),
    'asr' => _t('Asr', 'العصر'),
    'maghrib' => _t('Maghrib', 'المغرب'),
    'isha' => _t('Isha', 'العشاء'),
    _ => key,
  };

  /// Localized weekday short name for [weekday] (1 = Monday .. 7 = Sunday).
  String weekdayShort(int weekday) {
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const ar = ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
    final index = weekday - 1;
    if (index < 0 || index > 6) return '';
    return isArabic ? ar[index] : en[index];
  }

  /// Formats a calendar day as `M/D` for compact timeline labels.
  String shortDate(DateTime date) =>
      _t('${date.month}/${date.day}', '${date.day}/${date.month}');
}
