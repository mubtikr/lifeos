/// Feature-local bilingual copy for the Strategy War Room (EN/AR).
///
/// Kept inside `lib/features/war_room/` so the TASK-405 Allowed PR Scope stays
/// exact (shared ARB files belong to other tasks) — same convention as
/// `health_strings.dart` and `menubar_strings.dart` (Doc 01 §8-11).
library;

import 'package:material_ui/material_ui.dart';

/// Exact War Room copy in both supported languages.
class WarRoomStrings {
  const WarRoomStrings._(this.isArabic, {this.isMac = true});

  /// Resolves the copy for the active [context] locale.
  factory WarRoomStrings.of(BuildContext context, {bool isMac = true}) =>
      WarRoomStrings._(
        Localizations.localeOf(context).languageCode == 'ar',
        isMac: isMac,
      );

  /// Test/helper constructor for an explicit locale and platform.
  factory WarRoomStrings.forPlatform({
    required bool isArabic,
    required bool isMac,
  }) => WarRoomStrings._(isArabic, isMac: isMac);

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Whether keyboard hints render the Mac `⌘` glyph.
  final bool isMac;

  String _t(String en, String ar) => isArabic ? ar : en;

  // -------------------------------------------------------------- Rail

  /// Screen title.
  String get title => _t('Strategy War Room', 'غرفة الاستراتيجية');

  /// Rail group: review surfaces.
  String get groupReview => _t('REVIEW', 'المراجعة');

  /// Rail group: work surfaces.
  String get groupWork => _t('WORK', 'العمل');

  /// Rail group: life modules.
  String get groupModules => _t('MODULES', 'الوحدات');

  /// Rail group: system surfaces.
  String get groupSystem => _t('SYSTEM', 'النظام');

  /// Left rail item: Today.
  String get today => _t('Today', 'اليوم');

  /// Left rail item: Weekly War Room.
  String get weeklyWarRoom => _t('Weekly War Room', 'غرفة الحرب الأسبوعية');

  /// Left rail item: Memory Timeline.
  String get memoryTimeline => _t('Memory Timeline', 'الخط الزمني للملاحظات');

  /// Left rail item: ClickUp Workspaces.
  String get clickupWorkspaces =>
      _t('ClickUp Workspaces', 'مساحات عمل ClickUp');

  /// Left rail item: Finance Ledger.
  String get financeLedger => _t('Finance Ledger', 'السجل المالي');

  /// Left rail item: Health & Habits.
  String get healthHabits => _t('Health & Habits', 'الصحة والعادات');

  /// Left rail item: Knowledge Library.
  String get knowledgeLibrary => _t('Knowledge Library', 'مكتبة المعرفة');

  /// Left rail item: Connectors & Settings.
  String get connectorsSettings =>
      _t('Connectors & Settings', 'التكاملات والإعدادات');

  /// Settings sub-row: Grace Mode.
  String get graceMode => _t('Grace Mode', 'وضع الراحة والتعافي');

  /// Settings sub-row: Memory Inspector.
  String get memoryInspector => _t('Memory Inspector', 'مستكشف الذاكرة');

  /// Split row: export data.
  String get exportData => _t('Export data', 'تصدير البيانات');

  /// Split row: delete account.
  String get deleteAccount => _t('Delete account', 'حذف الحساب');

  /// Legacy combined label retained for compatibility.
  String get exportDeleteAccount => _t(
    'Export / Delete Account',
    'تصدير البيانات / حذف الحساب',
  );

  /// Tooltip/semantics: collapse the left rail.
  String get collapseRail => _t('Collapse navigation', 'طيّ التنقل');

  /// Tooltip/semantics: expand the left rail.
  String get expandRail => _t('Expand navigation', 'توسيع التنقل');

  /// Tooltip/semantics: collapse the right inspector.
  String get collapseInspector => _t('Collapse inspector', 'طيّ لوحة المساعد');

  /// Tooltip/semantics: expand the right inspector.
  String get expandInspector => _t('Expand inspector', 'توسيع لوحة المساعد');

  /// Tooltip/semantics: collapse the center canvas.
  String get collapseCanvas => _t('Collapse canvas', 'طيّ مساحة العمل');

  /// Tooltip/semantics: expand the center canvas.
  String get expandCanvas => _t('Expand canvas', 'توسيع مساحة العمل');

  // ------------------------------------------------------------ Command bar

  /// Command trigger in the top bar.
  String get paletteTrigger => isMac
      ? _t('Commands ⌘K', 'الأوامر ⌘K')
      : _t('Commands Ctrl+K', 'الأوامر Ctrl+K');

  /// Cmd+K hint shown in the top bar (legacy copy retained).
  String paletteHint({bool? mac}) {
    final useMac = mac ?? isMac;
    return useMac
        ? _t('Press ⌘K for commands', 'اضغط ⌘K للأوامر')
        : _t('Press Ctrl+K for commands', 'اضغط Ctrl+K للأوامر');
  }

  /// Palette title.
  String get paletteTitle => _t('Command Palette', 'لوحة الأوامر');

  /// Palette search field hint.
  String get paletteSearchHint =>
      _t('Jump to a section or action…', 'انتقل إلى قسم أو إجراء…');

  /// Palette empty result copy.
  String get paletteEmpty => _t(
    'No matching results. Try another word.',
    'لا توجد نتائج مطابقة. جرّب كلمة أخرى.',
  );

  /// Palette dismiss hint with LTR isolates around the key glyphs.
  String get paletteDismissHint => isArabic
      ? '\u2066Esc\u2069 للإغلاق · \u2066↑↓\u2069 للتنقل · '
            '\u2066Enter\u2069 للاختيار'
      : 'Esc to close · ↑↓ to move · Enter to choose';

  /// Palette section: navigation destinations.
  String get paletteSections => _t('Sections', 'الأقسام');

  /// Palette section: real actions.
  String get paletteActions => _t('Actions', 'الإجراءات');

  /// Palette section: settings destinations.
  String get paletteSettings => _t('Settings', 'الإعدادات');

  /// Palette section: recent commands.
  String get paletteRecent => _t('Recent', 'الأخيرة');

  /// Palette action: open Today.
  String get actionToday => _t('Open Today timeline', 'افتح خط اليوم');

  /// Palette action: open Weekly War Room.
  String get actionWeekly =>
      _t('Open Weekly War Room', 'افتح غرفة الحرب الأسبوعية');

  /// Palette action: open Memory Timeline.
  String get actionMemory =>
      _t('Open Memory Timeline', 'افتح الخط الزمني للملاحظات');

  /// Palette action: open ClickUp Workspaces.
  String get actionClickup =>
      _t('Open ClickUp Workspaces', 'افتح مساحات عمل ClickUp');

  /// Palette action: open Finance Ledger.
  String get actionFinance => _t('Open Finance Ledger', 'افتح السجل المالي');

  /// Palette action: open Health & Habits.
  String get actionHealth => _t('Open Health & Habits', 'افتح الصحة والعادات');

  /// Palette action: open Knowledge Library.
  String get actionKnowledge =>
      _t('Open Knowledge Library', 'افتح مكتبة المعرفة');

  /// Palette action: open Connectors & Settings.
  String get actionSettings =>
      _t('Open Connectors & Settings', 'افتح التكاملات والإعدادات');

  /// Palette action: open Memory Inspector.
  String get actionMemoryInspector =>
      _t('Open Memory Inspector', 'افتح مستكشف الذاكرة');

  /// Palette action: switch to the Day grid.
  String get actionDayView =>
      _t('Switch to Day grid', 'الانتقال إلى عرض اليوم');

  /// Palette action: switch to the Week grid.
  String get actionWeekView =>
      _t('Switch to Week grid', 'الانتقال إلى عرض الأسبوع');

  /// Palette action: refresh the dashboard.
  String get actionRefresh =>
      _t('Refresh War Room data', 'تحديث بيانات غرفة الاستراتيجية');

  /// Palette action: run the weekly review.
  String get actionRunReview =>
      _t('Run weekly review', 'ابدأ المراجعة الأسبوعية');

  /// Palette action: refresh today's briefing.
  String get actionRefreshBriefing =>
      _t('Refresh today’s briefing', 'حدّث ملخص اليوم');

  /// Palette action: toggle the inspector.
  String get actionToggleInspector =>
      _t('Toggle inspector', 'إظهار/طيّ لوحة المساعد');

  /// Palette action: collapse/expand the rail.
  String get actionToggleRail =>
      _t('Toggle navigation rail', 'إظهار/طيّ شريط التنقل');

  /// Palette action: collapse/expand the canvas.
  String get actionToggleCanvas =>
      _t('Toggle main canvas', 'إظهار/طيّ مساحة العمل');

  /// Palette action: open the proposals tab.
  String get actionOpenProposals =>
      _t('Review schedule proposals', 'مراجعة مقترحات الجدولة');

  /// Palette action: open the review tab.
  String get actionOpenReview =>
      _t('Open weekly review', 'افتح المراجعة الأسبوعية');

  /// Palette preview: Day grid.
  String get detailDayGrid => _t(
    'Actual vs planned, hour by hour',
    'الفعلي مقابل المخطّط، ساعة بساعة',
  );

  /// Palette preview: Week chart.
  String get detailWeekChart => _t(
    'Seven-day telemetry bars in minutes',
    'أعمدة قياسات السبعة أيام بالدقائق',
  );

  /// Palette preview: refresh dashboard.
  String get detailRefresh =>
      _t('Reload the latest dashboard snapshot', 'أعد تحميل أحدث لقطة للوحة');

  /// Palette preview: run weekly review.
  String get detailRunReview => _t(
    'Generate the weekly strategy review',
    'أنشئ المراجعة الأسبوعية',
  );

  /// Palette preview: refresh briefing.
  String get detailRefreshBriefing => _t(
    'Regenerate today’s AI briefing',
    'أعد توليد ملخص اليوم',
  );

  /// Palette preview: proposals tab.
  String get detailOpenProposals => _t(
    'Approve, shift or dismiss proposed slots',
    'وافق أو انقل أو تجاهل الفترات المقترحة',
  );

  /// Palette preview: review tab.
  String get detailOpenReview => _t(
    'Latest weekly review and insight cards',
    'أحدث مراجعة أسبوعية وبطاقات الرؤى',
  );

  /// Palette preview: toggle inspector.
  String get detailToggleInspector => _t(
    'Collapse or expand the right assistant',
    'طيّ أو توسيع المساعد في الجانب',
  );

  /// Palette preview: toggle rail.
  String get detailToggleRail => _t(
    'Collapse or expand the left navigation',
    'طيّ أو توسيع شريط التنقل',
  );

  /// Palette preview: toggle canvas.
  String get detailToggleCanvas => _t(
    'Collapse or expand the center desk',
    'طيّ أو توسيع مساحة العمل',
  );

  /// Compact keycap hint rendered beside palette rows.
  String get shortcutOpenPalette => isMac ? '⌘K' : 'Ctrl K';

  // ---------------------------------------------------------------- Canvas

  /// Center canvas heading: actual passive telemetry.
  String actualHeading({bool? mac}) {
    final useMac = mac ?? isMac;
    return useMac
        ? _t('Actual · Mac telemetry', 'الفعلي · قياسات جهاز Mac')
        : _t('Actual · Device telemetry', 'الفعلي · قياسات الجهاز');
  }

  /// Center canvas heading: planned anchors.
  String get plannedHeading => _t('Planned · Anchors', 'المخطّط · المرتكزات');

  /// Segmented control: day view.
  String get dayView => _t('Day', 'اليوم');

  /// Segmented control: week view.
  String get weekView => _t('Week', 'الأسبوع');

  /// Legend: actual telemetry.
  String get legendActual => _t('Actual', 'الفعلي');

  /// Legend: planned anchors.
  String get legendPlanned => _t('Planned', 'المخطّط');

  /// Legend: Highlight anchor.
  String get legendHighlight => _t('Highlight', 'إنجاز اليوم');

  /// Legend: prayer anchors.
  String get legendPrayers => _t('Prayers', 'الصلاة');

  /// Legend: proposed slots.
  String get legendProposals => _t('Proposals', 'المقترحات');

  /// Legend: now marker.
  String get legendNow => _t('Now', 'الآن');

  /// Label for the Highlight anchor row.
  String get highlightLabel => _t('Highlight', 'إنجاز اليوم');

  /// Label for the prayer anchor row.
  String get prayersLabel => _t('Prayer anchors', 'مرتكزات الصلاة');

  /// Label for the focused-time metric.
  String get deepWorkLabel => _t('Deep Work', 'عمل عميق');

  /// Label for the maintenance-time metric.
  String get workMaintenanceLabel => _t('Work Maintenance', 'أعمال المتابعة');

  /// Label for the drift metric.
  String get driftLabel => _t('Drift', 'تشتت');

  /// Label for other/unclassified actual time.
  String get otherLabel => _t('Other', 'أخرى');

  /// Label for the actual telemetry lane.
  String get actualLaneLabel => _t('Actual', 'الفعلي');

  /// Label for the planned anchors lane.
  String get plannedLaneLabel => _t('Planned', 'المخطّط');

  /// Label for calendar events layer.
  String get calendarLayerLabel => _t('Calendar', 'التقويم');

  /// Label for today's now marker.
  String get nowLabel => _t('Now', 'الآن');

  /// Label for active laser focus.
  String get laserActive => _t('Laser focus active', 'وضع الليزر نشط');

  /// Label when laser focus is idle.
  String get laserIdle => _t('Laser focus idle', 'وضع الليزر غير نشط');

  /// Label for an all-day calendar entry.
  String get allDayLabel => _t('All day', 'طوال اليوم');

  /// Label for a proposed-slot marker on the day grid.
  String get proposedMarkerLabel => _t('Proposed', 'مقترح');

  /// Label for an approved slot on the day grid.
  String get approvedMarkerLabel =>
      _t('Added to calendar', 'أُضيف إلى التقويم');

  /// Label for a rejected/dismissed proposal marker.
  String get dismissedMarkerLabel => _t('Dismissed', 'مُتجاهل');

  /// Placeholder line when a day has telemetry but no planned anchors.
  String get nothingPlannedForDay => _t(
    'No Highlight or prayer logged for this day.',
    'لم تسجّل إنجازاً أو صلاةً لهذا اليوم.',
  );

  /// Placeholder line when a day has anchors but no telemetry.
  String get noTelemetryForDay => _t(
    'No Mac telemetry received for this day.',
    'لم تستلم قياسات جهاز Mac لهذا اليوم.',
  );

  /// Placeholder line when a day has no blocks at all.
  String get noActualBlocksForDay => _t(
    'No actual blocks recorded for this day.',
    'لم تُسجّل فترات فعلية لهذا اليوم.',
  );

  /// Placeholder line when a day has no planned anchors.
  String get noPlannedAnchorsForDay =>
      _t('Nothing planned for this day.', 'لا شيء مخطّط لهذا اليوم.');

  /// Sum of recorded minutes for the day.
  String totalActualLabel(int minutes) => _t(
    'Actual: ${minutesLabel(minutes)}',
    'الفعلي: ${minutesLabel(minutes)}',
  );

  /// Sum of focused minutes for the day.
  String totalFocusedLabel(int minutes) => _t(
    'Focused: ${minutesLabel(minutes)}',
    'التركيز: ${minutesLabel(minutes)}',
  );

  /// Week-over-week delta copy.
  String weekDelta(int deltaMinutes) {
    if (deltaMinutes == 0) {
      return _t('Same as last week', 'مثل الأسبوع الماضي');
    }
    final minutes = deltaMinutes.abs();
    final amount = minutesLabel(minutes);
    if (deltaMinutes > 0) {
      return _t('+$amount vs last week', '+$amount عن الأسبوع الماضي');
    }
    return _t('−$amount vs last week', '−$amount عن الأسبوع الماضي');
  }

  /// Compact y-axis minutes label (`480m` / `٤٨٠ د`).
  String minutesAxisLabel(int minutes) =>
      isArabic ? '${_localizeDigits(minutes.toString())} د' : '${minutes}m';

  /// Unit label for minutes (ICU plural rules).
  String minutesLabel(int minutes) {
    if (!isArabic) {
      return minutes == 1 ? '1 minute' : '$minutes minutes';
    }
    if (minutes == 1) return 'دقيقة واحدة';
    if (minutes == 2) return 'دقيقتان';
    final digits = _localizeDigits(minutes.toString());
    if (minutes >= 3 && minutes <= 10) return '$digits دقائق';
    return '$digits دقيقة';
  }

  /// Accessible label describing a planned Highlight window.
  String highlightWindowSemantics(String title, String window) =>
      _t('Highlight $title, $window', 'إنجاز اليوم $title، $window');

  /// Accessible label describing an actual telemetry block.
  String actualBlockSemantics(String title, String window, int minutes) => _t(
    'Actual block $title, $window, ${minutesLabel(minutes)}',
    'فترة فعلية $title، $window، ${minutesLabel(minutes)}',
  );

  /// Accessible label describing a prayer anchor.
  String prayerAnchorSemantics(String name, String status, String window) => _t(
    '$name, $status, $window',
    '$name، $status، $window',
  );

  /// Accessible label describing a timeline/calendar entry.
  String timelineEntrySemantics(String title, String window) =>
      _t('$title, $window', '$title، $window');

  /// Tooltip describing a week telemetry bar.
  String weekBarTooltip({
    required String dayLabel,
    required int focusedMinutes,
    required int maintenanceMinutes,
    required int driftMinutes,
  }) => _t(
    '$dayLabel · Focused ${minutesLabel(focusedMinutes)} · '
        'Maintenance ${minutesLabel(maintenanceMinutes)} · '
        'Drift ${minutesLabel(driftMinutes)}',
    '$dayLabel · تركيز ${minutesLabel(focusedMinutes)} · '
        'متابعة ${minutesLabel(maintenanceMinutes)} · '
        'تشتت ${minutesLabel(driftMinutes)}',
  );

  /// Formatted clock range `HH:mm–HH:mm`.
  String clockRange(DateTime start, DateTime end) =>
      _isolateLtr('${clock(start)}–${clock(end)}');

  // ------------------------------------------------------- Five-state faces

  /// Empty title (no Highlight yet).
  String get emptyTitle => _t(
    'The Strategy War Room begins with your first locked-in Highlight.',
    'تبدأ غرفة الاستراتيجية مع أول إنجاز مثبّت.',
  );

  /// Empty guidance.
  String get emptyMessage => _t(
    'Lock today’s Highlight, then follow your actual time beside your '
        'planned anchors.',
    'ثبّت إنجاز اليوم ثم تابع وقتك الفعلي إلى جانب مرتكزاتك المخططة.',
  );

  /// Empty primary CTA.
  String get emptyCta => _t('Lock today’s Highlight', 'ثبّت إنجاز اليوم');

  /// Empty memory timeline title.
  String get memoryEmptyTitle =>
      _t('Your notes will appear here', 'ستظهر ملاحظاتك هنا');

  /// Empty memory timeline message.
  String get memoryEmptyMessage => _t(
    'Facts you confirm and books you add will appear on this timeline.',
    'الحقائق التي تؤكدها والكتب التي تضيفها ستظهر في هذا الخط الزمني.',
  );

  /// Empty memory timeline CTA.
  String get memoryEmptyCta =>
      _t('Open Knowledge Library', 'افتح مكتبة المعرفة');

  /// Empty ClickUp workspaces title.
  String get clickupEmptyTitle =>
      _t('No ClickUp workspace connected yet', 'لم تُربط مساحة ClickUp بعد');

  /// Empty ClickUp workspaces message.
  String get clickupEmptyMessage => _t(
    'Connect a ClickUp workspace to see its tasks here.',
    'اربط مساحة عمل ClickUp لعرض مهامها هنا.',
  );

  /// ClickUp connect CTA.
  String get clickupConnectCta => _t('Connect ClickUp', 'اربط ClickUp');

  /// Section error title.
  String get errorTitle => _t(
    'The Strategy War Room couldn’t load',
    'تعذّر تحميل غرفة الاستراتيجية',
  );

  /// Section error message.
  String get errorMessage => _t(
    'Try again — your data is safely stored.',
    'أعد المحاولة — بياناتك محفوظة بأمان.',
  );

  /// Retry label.
  String get retry => _t('Retry', 'أعد المحاولة');

  /// Offline/Cached banner copy.
  String get offlineBanner => _t(
    'Offline — showing the last cached data.',
    'غير متصل — نعرض آخر بيانات محفوظة.',
  );

  /// Offline banner with last-sync detail.
  String offlineBannerWithSync(String syncLabel) => _t(
    'Offline — showing the last cached data. Last synced $syncLabel.',
    'غير متصل — نعرض آخر بيانات محفوظة. آخر مزامنة $syncLabel.',
  );

  /// Refresh label.
  String get refresh => _t('Refresh', 'تحديث');

  /// Last sync label prefix.
  String lastSynced(String time) => _t('Last synced $time', 'آخر مزامنة $time');

  /// Syncing state label.
  String get syncing => _t('Syncing…', 'جارٍ التحديث…');

  // ------------------------------------------------------ Min-width notice

  /// Sub-1024px guidance title.
  String get minWidthTitle => _t(
    'Widen the window to 1024px or more to open the Strategy War Room.',
    'وسّع النافذة إلى 1024 بكسل أو أكثر لفتح غرفة الاستراتيجية.',
  );

  /// Sub-1024px subcopy.
  String get minWidthSubcopy => _t(
    'The Strategy War Room is designed for a desktop screen.',
    'غرفة الاستراتيجية مصمّمة لشاشة الحاسوب.',
  );

  /// Mobile/compact gate title.
  String get desktopRequiredTitle => _t(
    'The Strategy War Room is on desktop',
    'غرفة الاستراتيجية على الحاسوب',
  );

  /// Mobile/compact gate message.
  String get desktopRequiredMessage => _t(
    'Open the Strategy War Room from the desktop app for the full desk.',
    'افتح غرفة الاستراتيجية من تطبيق الحاسوب لتجربة المكتب الكاملة.',
  );

  /// Back to Pulse action.
  String get backToPulse => _t('Back to Pulse', 'العودة إلى النبض');

  // ------------------------------------------------------------- Inspector

  /// Inspector heading (System 2 Context Assistant).
  String get inspectorTitle =>
      _t('System 2 Context Assistant', 'مساعد السياق الذكي');

  /// Inspector tab: assistant.
  String get inspectorTabAssistant => _t('Assistant', 'المساعد');

  /// Inspector tab: proposals.
  String get inspectorTabProposals => _t('Proposals', 'المقترحات');

  /// Inspector tab: weekly review.
  String get inspectorTabReview => _t('Review', 'المراجعة');

  /// Inspector priority-breakdown heading.
  String get priorityTitle => _t('Priority breakdown', 'توزيع وقت اليوم');

  /// Inspector linked books/notes heading.
  String get linkedNotesTitle =>
      _t('Linked books & notes', 'كتب وملاحظات مرتبطة');

  /// Inspector linked books/notes heading for the library link.
  String get openLibrary => _t('Open library', 'افتح المكتبة');

  /// Show-more suffix for linked notes.
  String moreNotes(int count) => _t('+$count more', '+$count أخرى');

  /// Inspector weekly review studio heading.
  String get reviewStudioTitle =>
      _t('Weekly Strategy Review Studio', 'المراجعة الأسبوعية');

  /// Briefing label.
  String get briefingLabel => _t('Today’s briefing', 'ملخص اليوم');

  /// No briefing copy.
  String get noBriefing => _t(
    'Today’s briefing hasn’t been prepared yet.',
    'لم نُعدّ ملخص اليوم بعد.',
  );

  /// Refresh briefing action.
  String get refreshBriefing => _t('Refresh briefing', 'حدّث الملخص');

  /// Briefing cached indicator.
  String get briefingCached => _t('Saved briefing', 'ملخص محفوظ');

  /// Briefing refresh failed copy.
  String get briefingRefreshFailed => _t(
    'Couldn’t refresh the briefing. Try again.',
    'تعذّر تحديث الملخص. حاول مرة أخرى.',
  );

  /// No linked notes copy.
  String get noLinkedNotes =>
      _t('No linked notes yet.', 'لا توجد ملاحظات مرتبطة بعد.');

  /// No strategy review copy.
  String get noReview => _t(
    'Your weekly review hasn’t started yet — begin your first review.',
    'لم تبدأ مراجعتك الأسبوعية بعد — ابدأ أول مراجعة.',
  );

  /// Run weekly review action.
  String get runReview => _t('Run weekly review', 'ابدأ المراجعة الأسبوعية');

  /// In-flight weekly review copy.
  String get runningReview =>
      _t('Preparing your weekly review…', 'جارٍ إعداد المراجعة الأسبوعية…');

  /// Calm failure copy when the review run fails.
  String get reviewFailed => _t(
    'The weekly review couldn’t be prepared right now. Try again shortly.',
    'تعذّر إعداد المراجعة الأسبوعية الآن. أعد المحاولة بعد قليل.',
  );

  /// Deferred weekly review title (HTTP 202).
  String get reviewDeferredTitle => _t(
    'Weekly review is queued for later',
    'المراجعة الأسبوعية مؤجلة مؤقتًا',
  );

  /// Calm deferred weekly review explanation.
  String reviewDeferredMessage({int? retryAfterSeconds, String? resetsAt}) {
    final minutes = retryAfterSeconds == null
        ? null
        : (retryAfterSeconds / 60).ceil().clamp(1, 1440);
    if (minutes == null) {
      return _t(
        'Your quota is busy right now. We’ll keep your place — '
            'retry in a little while.',
        'الحصة مشغولة الآن. نحفظ مكانك — '
            'أعد المحاولة بعد قليل.',
      );
    }
    return _t(
      'Your quota is busy right now. Try again in about '
          '${minutesLabel(minutes)}.',
      'الحصة مشغولة الآن. أعد المحاولة خلال '
          '${minutesLabel(minutes)} تقريبًا.',
    );
  }

  /// Deferred quota indicator.
  String quotaUsed(int percent) {
    final digits = _localizeDigits(percent.toString());
    return _t(
      '$digits% of this window’s quota used',
      'استُخدم $digits% من حصة هذه الفترة',
    );
  }

  /// Retry label for a deferred review.
  String get retryReview => _t('Retry review', 'أعد المحاولة');

  /// Review week label (legacy string form).
  String reviewWeek(String weekStart) =>
      _t('Week of $weekStart', 'أسبوع $weekStart');

  /// Format a review week heading from its start instant.
  String formatReviewWeek(DateTime weekStart) {
    final local = weekStart.toLocal();
    if (isArabic) {
      final day = _localizeDigits(local.day.toString());
      final year = _localizeDigits(local.year.toString());
      final month = _arabicMonths[local.month - 1];
      return 'أسبوع $day $month $year';
    }
    final month = _englishMonths[local.month - 1];
    return 'Week of $month ${local.day}, ${local.year}';
  }

  /// Generated timestamp line.
  String generatedAt(String formatted) =>
      _t('Generated $formatted', 'أُنشئ $formatted');

  /// Cards attached to the review.
  String reviewCards(int count) {
    if (!isArabic) {
      return count == 1 ? '1 insight card' : '$count insight cards';
    }
    final digits = _localizeDigits(count.toString());
    if (count == 1) return 'بطاقة رؤى واحدة';
    if (count == 2) return 'بطاقتا رؤى';
    if (count >= 3 && count <= 10) return '$digits بطاقات رؤى';
    return '$digits بطاقة رؤى';
  }

  /// Inspector empty title.
  String get inspectorEmptyTitle => _t(
    'The context assistant is waiting for your data',
    'مساعد السياق بانتظار بياناتك',
  );

  /// Inspector empty message.
  String get inspectorEmptyMessage => _t(
    'Your briefing, linked notes and weekly review will appear here.',
    'سيظهر هنا ملخص اليوم والملاحظات المرتبطة والمراجعة الأسبوعية.',
  );

  /// Localized prayer name.
  String prayerName(String key) => switch (key) {
    'fajr' => _t('Fajr', 'الفجر'),
    'dhuhr' => _t('Dhuhr', 'الظهر'),
    'asr' => _t('Asr', 'العصر'),
    'maghrib' => _t('Maghrib', 'المغرب'),
    'isha' => _t('Isha', 'العشاء'),
    _ => key,
  };

  /// Localized prayer status label.
  String prayerStatus(String status) => switch (status) {
    'prayed' ||
    'logged' ||
    'completed' ||
    'on_time' ||
    'ontime' ||
    'done' => _t('Logged', 'تمّت'),
    'congregation' || 'jamaah' => _t('In congregation', 'جماعة'),
    'late' || 'qada' => _t('Late', 'متأخرة'),
    'missed' || 'skipped' => _t('Not logged', 'لم تُسجّل'),
    'pending' || 'upcoming' => _t('Upcoming', 'لم يحن بعد'),
    _ => _t('Scheduled', 'في وقتها'),
  };

  /// Localized cognitive/focus class label.
  String focusClassLabel(String focusClass) => switch (focusClass) {
    'deep_creative' || 'deep' || 'focused' => _t('Deep work', 'عمل عميق'),
    'operational_work' || 'maintenance' => _t('Maintenance', 'أعمال المتابعة'),
    'drift' || 'distraction' => _t('Drift', 'تشتت'),
    'light_admin' => _t('Light admin', 'أعمال إدارية خفيفة'),
    'physical_errand' => _t('Errands', 'مشاوير'),
    'social_relational' => _t('Connection', 'تواصل'),
    'other' => _t('Other', 'أخرى'),
    _ => _t('Other', 'أخرى'),
  };

  /// Localized ClickUp workspace tag.
  String clickupWorkspaceTag(String? raw) => switch (raw) {
    'career_income' || 'work' || 'Work' => _t('Work', 'العمل'),
    'business_mission' || 'private' || 'Private' => _t(
      'Private project',
      'المشروع الخاص',
    ),
    null || '' => _t('Workspace', 'مساحة عمل'),
    _ => _t('Workspace', 'مساحة عمل'),
  };

  /// Localized ClickUp status.
  String clickupStatus(String? raw) => switch (raw) {
    'open' || 'to_do' || 'todo' || 'to do' => _t('Open', 'مفتوحة'),
    'in_progress' || 'in progress' || 'inprogress' => _t(
      'In progress',
      'قيد التنفيذ',
    ),
    'done' || 'completed' => _t('Done', 'مكتملة'),
    'closed' => _t('Closed', 'مغلقة'),
    'review' || 'in_review' => _t('In review', 'قيد المتابعة'),
    _ => _t('In review', 'قيد المتابعة'),
  };

  /// ClickUp grouping heading: work workspace.
  String get clickupGroupWork => _t('Work', 'العمل');

  /// ClickUp grouping heading: private workspace.
  String get clickupGroupPrivate => _t('Private', 'الخاص');

  /// ClickUp task due chip (deterministic localized date).
  String clickupDue(DateTime due) {
    final local = due.toLocal();
    return _t('Due ${shortDate(local)}', 'مستحقة ${shortDate(local)}');
  }

  /// ClickUp complete action.
  String get clickupComplete => _t('Complete', 'إكمال');

  /// ClickUp focus action.
  String get clickupFocus => _t('Focus', 'بدء التركيز');

  /// ClickUp priority label.
  String clickupPriority(int? priority) => switch (priority) {
    1 || 2 => _t('High priority', 'أولوية عالية'),
    3 => _t('Medium priority', 'أولوية متوسطة'),
    4 => _t('Low priority', 'أولوية منخفضة'),
    _ => '',
  };

  /// Memory note heading alias.
  String get memoryTimelineTitle =>
      _t('Memory Timeline', 'الخط الزمني للملاحظات');

  /// Localized source/type label for a linked note.
  ///
  /// Accepts either a single source key or a composite subtitle such as
  /// `book · knowledge`, localizing each segment.
  String linkedNoteType(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return _linkedNoteTypeToken('');
    if (trimmed.contains('·')) {
      final parts = [
        for (final part in trimmed.split('·'))
          if (part.trim().isNotEmpty) _linkedNoteTypeToken(part.trim()),
      ];
      if (parts.isNotEmpty) return parts.join(' · ');
    }
    return _linkedNoteTypeToken(trimmed);
  }

  String _linkedNoteTypeToken(String raw) => switch (raw) {
    'book' => _t('Book', 'كتاب'),
    'course' => _t('Course', 'دورة'),
    'note' => _t('Note', 'ملاحظة'),
    'fact' => _t('Fact', 'حقيقة'),
    'highlight' => _t('Highlight', 'إنجاز اليوم'),
    'knowledge' || '' => _t('Knowledge', 'معرفة'),
    'memory' => _t('Memory', 'ذاكرة'),
    'finance' => _t('Finance', 'مالية'),
    'health' || 'health_habits' => _t('Health', 'صحة'),
    'career' || 'career_income' => _t('Career', 'مهنة'),
    'business' || 'business_mission' => _t('Business', 'مشروع'),
    'spiritual' || 'deen' => _t('Spiritual', 'روحاني'),
    'relationships' => _t('Relationships', 'علاقات'),
    _ => _t('Note', 'ملاحظة'),
  };

  /// Localized insight card kind title with safe fallback.
  String reviewCardKind(String? kind, {String? fallbackTitle}) {
    final title = switch (kind) {
      'weekly_scorecard' => _t('Weekly scorecard', 'بطاقة النتائج الأسبوعية'),
      'supervisor_proposal' => _t('Schedule proposal', 'مقترح جدولة'),
      'mcp_approval' => _t('Integration approval', 'موافقة تكامل'),
      'acquisition_roi' => _t('Acquisition ROI', 'عائد الاستحواذ'),
      _ => null,
    };
    if (title != null) return title;
    final trimmed = fallbackTitle?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return _t('Insight card', 'بطاقة رؤى');
  }

  /// Localized proposal source module label.
  String proposalSourceLabel(String module) => switch (module) {
    'finance' => _t('Finance', 'المالية'),
    'health' || 'health_habits' => _t('Health', 'الصحة'),
    'career' || 'career_income' => _t('Career', 'المهنة'),
    'business' || 'business_mission' => _t('Business', 'المشروع'),
    'knowledge' => _t('Knowledge', 'المعرفة'),
    'spiritual' || 'deen' => _t('Spiritual', 'الروحاني'),
    'relationships' => _t('Relationships', 'العلاقات'),
    'horizon' || 'calendar' => _t('Calendar', 'التقويم'),
    _ => _t('Schedule', 'الجدولة'),
  };

  // ---------------------------------------------------------------- Dates

  /// Localized weekday short name for [weekday] (1 = Monday .. 7 = Sunday).
  String weekdayShort(int weekday) {
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const ar = ['إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];
    final index = weekday - 1;
    if (index < 0 || index > 6) return '';
    return isArabic ? ar[index] : en[index];
  }

  /// Formats a calendar day as `M/d` / `d/M` for compact timeline labels.
  String shortDate(DateTime date) => isArabic
      ? '${_localizeDigits(date.day.toString())}/'
            '${_localizeDigits(date.month.toString())}'
      : '${date.month}/${date.day}';

  /// Formats a long localized date (`Dec 14, 2026` / `١٤ ديسمبر ٢٠٢٦`).
  String longDate(DateTime date) {
    if (isArabic) {
      return '${_localizeDigits(date.day.toString())} '
          '${_arabicMonths[date.month - 1]} '
          '${_localizeDigits(date.year.toString())}';
    }
    return '${_englishMonths[date.month - 1]} ${date.day}, ${date.year}';
  }

  /// Formats a localized week range heading.
  String weekRange(DateTime start, DateTime end) {
    final from = start.toLocal();
    final to = end.toLocal();
    if (isArabic) {
      final a =
          '${_localizeDigits(from.day.toString())} '
          '${_arabicMonths[from.month - 1]}';
      final b =
          '${_localizeDigits(to.day.toString())} '
          '${_arabicMonths[to.month - 1]}';
      if (from.month == to.month) {
        return '${_localizeDigits(from.day.toString())}–'
            '${_localizeDigits(to.day.toString())} '
            '${_arabicMonths[to.month - 1]} '
            '${_localizeDigits(to.year.toString())}';
      }
      return '$a – $b ${_localizeDigits(to.year.toString())}';
    }
    final fromMonth = _englishMonths[from.month - 1];
    final toMonth = _englishMonths[to.month - 1];
    if (from.month == to.month && from.year == to.year) {
      return '$fromMonth ${from.day}–${to.day}, ${to.year}';
    }
    return '$fromMonth ${from.day} – $toMonth ${to.day}, ${to.year}';
  }

  /// Formats a 24-hour clock label (`HH:mm`), localized digits in Arabic.
  String clock(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    final raw = '${two(value.hour)}:${two(value.minute)}';
    return isArabic ? _localizeDigits(raw) : raw;
  }

  /// Formats a localized hour axis label (`05:00`).
  String hourLabel(int hour) {
    String two(int n) => n.toString().padLeft(2, '0');
    final raw = '${two(hour)}:00';
    return isArabic ? _localizeDigits(raw) : raw;
  }

  /// Formats a day number for the week grid header.
  String dayNumber(DateTime date) =>
      isArabic ? _localizeDigits(date.day.toString()) : '${date.day}';

  /// Formats the last-synced clock label for the top bar.
  String syncTime(DateTime at) => clock(at.toLocal());

  // ----------------------------------------------------------- Internals

  static const _englishMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const _arabicMonths = [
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

  static const _arabicIndic = [
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  static String _localizeDigits(String input) {
    final buffer = StringBuffer();
    for (final char in input.split('')) {
      final code = char.codeUnitAt(0);
      if (code >= 0x30 && code <= 0x39) {
        buffer.write(_arabicIndic[code - 0x30]);
      } else {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  static String _isolateLtr(String value) => '\u2066$value\u2069';
}
