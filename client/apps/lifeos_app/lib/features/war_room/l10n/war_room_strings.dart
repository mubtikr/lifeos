/// Bilingual copy wrapper for the Strategy War Room (EN/AR).
///
/// Copy lives in the shared `lib/l10n/app_*.arb` catalogs (T-P6-09); this
/// compatibility wrapper keeps call sites on [WarRoomStrings.of] and
/// [WarRoomStrings.forPlatform].
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact War Room copy in both supported languages.
class WarRoomStrings {
  const WarRoomStrings._(this._l10n, this.isArabic, {this.isMac = true});

  /// Resolves the copy for the active [context] locale.
  factory WarRoomStrings.of(BuildContext context, {bool isMac = true}) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return WarRoomStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
      isMac: isMac,
    );
  }

  /// Test/helper constructor for an explicit locale and platform.
  factory WarRoomStrings.forPlatform({
    required bool isArabic,
    required bool isMac,
  }) => WarRoomStrings._(
    lookupAppLocalizations(Locale(isArabic ? 'ar' : 'en')),
    isArabic,
    isMac: isMac,
  );

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Whether keyboard hints render the Mac `⌘` glyph.
  final bool isMac;

  // -------------------------------------------------------------- Rail

  /// Screen title.
  String get title => _l10n.warRoomTitle;

  /// Rail group: review surfaces.
  String get groupReview => _l10n.warRoomGroupReview;

  /// Rail group: work surfaces.
  String get groupWork => _l10n.warRoomGroupWork;

  /// Rail group: life modules.
  String get groupModules => _l10n.warRoomGroupModules;

  /// Rail group: system surfaces.
  String get groupSystem => _l10n.warRoomGroupSystem;

  /// Left rail item: Today.
  String get today => _l10n.warRoomToday;

  /// Left rail item: Weekly War Room.
  String get weeklyWarRoom => _l10n.warRoomWeeklyWarRoom;

  /// Left rail item: Memory Timeline.
  String get memoryTimeline => _l10n.warRoomMemoryTimeline;

  /// Left rail item: ClickUp Workspaces.
  String get clickupWorkspaces => _l10n.warRoomClickupWorkspaces;

  /// Left rail item: Finance Ledger.
  String get financeLedger => _l10n.warRoomFinanceLedger;

  /// Left rail item: Health & Habits.
  String get healthHabits => _l10n.warRoomHealthHabits;

  /// Left rail item: Knowledge Library.
  String get knowledgeLibrary => _l10n.warRoomKnowledgeLibrary;

  /// Left rail item: Connectors & Settings.
  String get connectorsSettings => _l10n.warRoomConnectorsSettings;

  /// Settings sub-row: Grace Mode.
  String get graceMode => _l10n.warRoomGraceMode;

  /// Settings sub-row: Memory Inspector.
  String get memoryInspector => _l10n.warRoomMemoryInspector;

  /// Split row: export data.
  String get exportData => _l10n.warRoomExportData;

  /// Split row: delete account.
  String get deleteAccount => _l10n.warRoomDeleteAccount;

  /// Legacy combined label retained for compatibility.
  String get exportDeleteAccount => _l10n.warRoomExportDeleteAccount;

  /// Tooltip/semantics: collapse the left rail.
  String get collapseRail => _l10n.warRoomCollapseRail;

  /// Tooltip/semantics: expand the left rail.
  String get expandRail => _l10n.warRoomExpandRail;

  /// Tooltip/semantics: collapse the right inspector.
  String get collapseInspector => _l10n.warRoomCollapseInspector;

  /// Tooltip/semantics: expand the right inspector.
  String get expandInspector => _l10n.warRoomExpandInspector;

  /// Tooltip/semantics: collapse the center canvas.
  String get collapseCanvas => _l10n.warRoomCollapseCanvas;

  /// Tooltip/semantics: expand the center canvas.
  String get expandCanvas => _l10n.warRoomExpandCanvas;

  // ------------------------------------------------------------ Command bar

  /// Command trigger in the top bar.
  String get paletteTrigger =>
      isMac ? _l10n.warRoomPaletteTrigger : _l10n.warRoomPaletteTrigger2;

  /// Cmd+K hint shown in the top bar (legacy copy retained).
  String paletteHint({bool? mac}) {
    final useMac = mac ?? isMac;
    return useMac ? _l10n.warRoomPaletteHint : _l10n.warRoomPaletteHint2;
  }

  /// Palette title.
  String get paletteTitle => _l10n.warRoomPaletteTitle;

  /// Palette search field hint.
  String get paletteSearchHint => _l10n.warRoomPaletteSearchHint;

  /// Palette empty result copy.
  String get paletteEmpty => _l10n.warRoomPaletteEmpty;

  /// Palette dismiss hint with LTR isolates around the key glyphs.
  String get paletteDismissHint => isArabic
      ? '\u2066Esc\u2069 للإغلاق · \u2066↑↓\u2069 للتنقل · '
            '\u2066Enter\u2069 للاختيار'
      : 'Esc to close · ↑↓ to move · Enter to choose';

  /// Palette section: navigation destinations.
  String get paletteSections => _l10n.warRoomPaletteSections;

  /// Palette section: real actions.
  String get paletteActions => _l10n.warRoomPaletteActions;

  /// Palette section: settings destinations.
  String get paletteSettings => _l10n.warRoomPaletteSettings;

  /// Palette section: recent commands.
  String get paletteRecent => _l10n.warRoomPaletteRecent;

  /// Palette action: open Today.
  String get actionToday => _l10n.warRoomActionToday;

  /// Palette action: open Weekly War Room.
  String get actionWeekly => _l10n.warRoomActionWeekly;

  /// Palette action: open Memory Timeline.
  String get actionMemory => _l10n.warRoomActionMemory;

  /// Palette action: open ClickUp Workspaces.
  String get actionClickup => _l10n.warRoomActionClickup;

  /// Palette action: open Finance Ledger.
  String get actionFinance => _l10n.warRoomActionFinance;

  /// Palette action: open Health & Habits.
  String get actionHealth => _l10n.warRoomActionHealth;

  /// Palette action: open Knowledge Library.
  String get actionKnowledge => _l10n.warRoomActionKnowledge;

  /// Palette action: open Connectors & Settings.
  String get actionSettings => _l10n.warRoomActionSettings;

  /// Palette action: open Memory Inspector.
  String get actionMemoryInspector => _l10n.warRoomActionMemoryInspector;

  /// Palette action: switch to the Day grid.
  String get actionDayView => _l10n.warRoomActionDayView;

  /// Palette action: switch to the Week grid.
  String get actionWeekView => _l10n.warRoomActionWeekView;

  /// Palette action: refresh the dashboard.
  String get actionRefresh => _l10n.warRoomActionRefresh;

  /// Palette action: run the weekly review.
  String get actionRunReview => _l10n.warRoomActionRunReview;

  /// Palette action: refresh today's briefing.
  String get actionRefreshBriefing => _l10n.warRoomActionRefreshBriefing;

  /// Palette action: toggle the inspector.
  String get actionToggleInspector => _l10n.warRoomActionToggleInspector;

  /// Palette action: collapse/expand the rail.
  String get actionToggleRail => _l10n.warRoomActionToggleRail;

  /// Palette action: collapse/expand the canvas.
  String get actionToggleCanvas => _l10n.warRoomActionToggleCanvas;

  /// Palette action: open the proposals tab.
  String get actionOpenProposals => _l10n.warRoomActionOpenProposals;

  /// Palette action: open the review tab.
  String get actionOpenReview => _l10n.warRoomActionOpenReview;

  /// Palette preview: Day grid.
  String get detailDayGrid => _l10n.warRoomDetailDayGrid;

  /// Palette preview: Week chart.
  String get detailWeekChart => _l10n.warRoomDetailWeekChart;

  /// Palette preview: refresh dashboard.
  String get detailRefresh => _l10n.warRoomDetailRefresh;

  /// Palette preview: run weekly review.
  String get detailRunReview => _l10n.warRoomDetailRunReview;

  /// Palette preview: refresh briefing.
  String get detailRefreshBriefing => _l10n.warRoomDetailRefreshBriefing;

  /// Palette preview: proposals tab.
  String get detailOpenProposals => _l10n.warRoomDetailOpenProposals;

  /// Palette preview: review tab.
  String get detailOpenReview => _l10n.warRoomDetailOpenReview;

  /// Palette preview: toggle inspector.
  String get detailToggleInspector => _l10n.warRoomDetailToggleInspector;

  /// Palette preview: toggle rail.
  String get detailToggleRail => _l10n.warRoomDetailToggleRail;

  /// Palette preview: toggle canvas.
  String get detailToggleCanvas => _l10n.warRoomDetailToggleCanvas;

  /// Compact keycap hint rendered beside palette rows.
  String get shortcutOpenPalette => isMac ? '⌘K' : '⌃K';

  // ---------------------------------------------------------------- Canvas

  /// Center canvas heading: actual passive telemetry.
  String actualHeading({bool? mac}) {
    final useMac = mac ?? isMac;
    return useMac ? _l10n.warRoomActualHeading : _l10n.warRoomActualHeading2;
  }

  /// Center canvas heading: planned anchors.
  String get plannedHeading => _l10n.warRoomPlannedHeading;

  /// Segmented control: day view.
  String get dayView => _l10n.warRoomDayView;

  /// Segmented control: week view.
  String get weekView => _l10n.warRoomWeekView;

  /// Legend: actual telemetry.
  String get legendActual => _l10n.warRoomLegendActual;

  /// Legend: planned anchors.
  String get legendPlanned => _l10n.warRoomLegendPlanned;

  /// Legend: Highlight anchor.
  String get legendHighlight => _l10n.warRoomLegendHighlight;

  /// Legend: prayer anchors.
  String get legendPrayers => _l10n.warRoomLegendPrayers;

  /// Legend: proposed slots.
  String get legendProposals => _l10n.warRoomLegendProposals;

  /// Legend: now marker.
  String get legendNow => _l10n.warRoomLegendNow;

  /// Label for the Highlight anchor row.
  String get highlightLabel => _l10n.warRoomLegendHighlight;

  /// Label for the prayer anchor row.
  String get prayersLabel => _l10n.warRoomPrayersLabel;

  /// Label for the focused-time metric.
  String get deepWorkLabel => _l10n.warRoomDeepWorkLabel;

  /// Label for the maintenance-time metric.
  String get workMaintenanceLabel => _l10n.warRoomWorkMaintenanceLabel;

  /// Label for the drift metric.
  String get driftLabel => _l10n.warRoomDriftLabel;

  /// Label for other/unclassified actual time.
  String get otherLabel => _l10n.warRoomOtherLabel;

  /// Label for the actual telemetry lane.
  String get actualLaneLabel => _l10n.warRoomLegendActual;

  /// Label for the planned anchors lane.
  String get plannedLaneLabel => _l10n.warRoomLegendPlanned;

  /// Label for calendar events layer.
  String get calendarLayerLabel => _l10n.warRoomCalendarLayerLabel;

  /// Label for today's now marker.
  String get nowLabel => _l10n.warRoomLegendNow;

  /// Label for active laser focus.
  String get laserActive => _l10n.warRoomLaserActive;

  /// Label when laser focus is idle.
  String get laserIdle => _l10n.warRoomLaserIdle;

  /// Label for an all-day calendar entry.
  String get allDayLabel => _l10n.warRoomAllDayLabel;

  /// Label for a proposed-slot marker on the day grid.
  String get proposedMarkerLabel => _l10n.warRoomProposedMarkerLabel;

  /// Label for an approved slot on the day grid.
  String get approvedMarkerLabel => _l10n.warRoomApprovedMarkerLabel;

  /// Label for a rejected/dismissed proposal marker.
  String get dismissedMarkerLabel => _l10n.warRoomDismissedMarkerLabel;

  /// Placeholder line when a day has telemetry but no planned anchors.
  String get nothingPlannedForDay => _l10n.warRoomNothingPlannedForDay;

  /// Placeholder line when a day has anchors but no telemetry.
  String get noTelemetryForDay => _l10n.warRoomNoTelemetryForDay;

  /// Placeholder line when a day has no blocks at all.
  String get noActualBlocksForDay => _l10n.warRoomNoActualBlocksForDay;

  /// Placeholder line when a day has no planned anchors.
  String get noPlannedAnchorsForDay => _l10n.warRoomNoPlannedAnchorsForDay;

  /// Sum of recorded minutes for the day.
  String totalActualLabel(int minutes) =>
      _l10n.warRoomTotalActualLabel(minutesLabel(minutes));

  /// Sum of focused minutes for the day.
  String totalFocusedLabel(int minutes) =>
      _l10n.warRoomTotalFocusedLabel(minutesLabel(minutes));

  /// Week-over-week delta copy.
  String weekDelta(int deltaMinutes) {
    if (deltaMinutes == 0) {
      return _l10n.warRoomWeekDelta;
    }
    final minutes = deltaMinutes.abs();
    final amount = minutesLabel(minutes);
    if (deltaMinutes > 0) {
      return _l10n.warRoomWeekDelta2(amount);
    }
    return _l10n.warRoomWeekDelta3(amount);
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
      _l10n.warRoomHighlightWindowSemantics(title, window);

  /// Accessible label describing an actual telemetry block.
  String actualBlockSemantics(String title, String window, int minutes) =>
      _l10n.warRoomActualBlockSemantics(
        title,
        window,
        minutesLabel(minutes),
      );

  /// Accessible label describing a prayer anchor.
  String prayerAnchorSemantics(String name, String status, String window) =>
      _l10n.warRoomPrayerAnchorSemantics(name, status, window);

  /// Accessible label describing a timeline/calendar entry.
  String timelineEntrySemantics(String title, String window) =>
      _l10n.warRoomTimelineEntrySemantics(title, window);

  /// Tooltip describing a week telemetry bar.
  String weekBarTooltip({
    required String dayLabel,
    required int focusedMinutes,
    required int maintenanceMinutes,
    required int driftMinutes,
  }) => _l10n.warRoomWeekBarTooltip(
    dayLabel,
    minutesLabel(focusedMinutes),
    minutesLabel(maintenanceMinutes),
    minutesLabel(driftMinutes),
  );

  /// Formatted clock range `HH:mm–HH:mm`.
  String clockRange(DateTime start, DateTime end) =>
      _isolateLtr('${clock(start)}–${clock(end)}');

  // ------------------------------------------------------- Five-state faces

  /// Empty title (no Highlight yet).
  String get emptyTitle => _l10n.warRoomEmptyTitle;

  /// Empty guidance.
  String get emptyMessage => _l10n.warRoomEmptyMessage;

  /// Empty primary CTA.
  String get emptyCta => _l10n.warRoomEmptyCta;

  /// Empty memory timeline title.
  String get memoryEmptyTitle => _l10n.warRoomMemoryEmptyTitle;

  /// Empty memory timeline message.
  String get memoryEmptyMessage => _l10n.warRoomMemoryEmptyMessage;

  /// Empty memory timeline CTA.
  String get memoryEmptyCta => _l10n.warRoomActionKnowledge;

  /// Empty ClickUp workspaces title.
  String get clickupEmptyTitle => _l10n.warRoomClickupEmptyTitle;

  /// Empty ClickUp workspaces message.
  String get clickupEmptyMessage => _l10n.warRoomClickupEmptyMessage;

  /// ClickUp connect CTA.
  String get clickupConnectCta => _l10n.warRoomClickupConnectCta;

  /// Section error title.
  String get errorTitle => _l10n.warRoomErrorTitle;

  /// Section error message.
  String get errorMessage => _l10n.warRoomErrorMessage;

  /// Retry label.
  String get retry => _l10n.warRoomRetry;

  /// Offline/Cached banner copy.
  String get offlineBanner => _l10n.warRoomOfflineBanner;

  /// Offline banner with last-sync detail.
  String offlineBannerWithSync(String syncLabel) =>
      _l10n.warRoomOfflineBannerWithSync(syncLabel);

  /// Refresh label.
  String get refresh => _l10n.warRoomRefresh;

  /// Last sync label prefix.
  String lastSynced(String time) => _l10n.warRoomLastSynced(time);

  /// Syncing state label.
  String get syncing => _l10n.warRoomSyncing;

  // ------------------------------------------------------ Min-width notice

  /// Sub-1024px guidance title.
  String get minWidthTitle => _l10n.warRoomMinWidthTitle;

  /// Sub-1024px subcopy.
  String get minWidthSubcopy => _l10n.warRoomMinWidthSubcopy;

  /// Mobile/compact gate title.
  String get desktopRequiredTitle => _l10n.warRoomDesktopRequiredTitle;

  /// Mobile/compact gate message.
  String get desktopRequiredMessage => _l10n.warRoomDesktopRequiredMessage;

  /// Back to Pulse action.
  String get backToPulse => _l10n.warRoomBackToPulse;

  // ------------------------------------------------------------- Inspector

  /// Inspector heading (System 2 Context Assistant).
  String get inspectorTitle => _l10n.warRoomInspectorTitle;

  /// Inspector tab: assistant.
  String get inspectorTabAssistant => _l10n.warRoomInspectorTabAssistant;

  /// Inspector tab: proposals.
  String get inspectorTabProposals => _l10n.warRoomLegendProposals;

  /// Inspector tab: weekly review.
  String get inspectorTabReview => _l10n.warRoomInspectorTabReview;

  /// Inspector priority-breakdown heading.
  String get priorityTitle => _l10n.warRoomPriorityTitle;

  /// Inspector linked books/notes heading.
  String get linkedNotesTitle => _l10n.warRoomLinkedNotesTitle;

  /// Inspector linked books/notes heading for the library link.
  String get openLibrary => _l10n.warRoomOpenLibrary;

  /// Show-more suffix for linked notes.
  String moreNotes(int count) => _l10n.warRoomMoreNotes('$count');

  /// Inspector weekly review studio heading.
  String get reviewStudioTitle => _l10n.warRoomReviewStudioTitle;

  /// Briefing label.
  String get briefingLabel => _l10n.warRoomBriefingLabel;

  /// No briefing copy.
  String get noBriefing => _l10n.warRoomNoBriefing;

  /// Refresh briefing action.
  String get refreshBriefing => _l10n.warRoomRefreshBriefing;

  /// Briefing cached indicator.
  String get briefingCached => _l10n.warRoomBriefingCached;

  /// Briefing refresh failed copy.
  String get briefingRefreshFailed => _l10n.warRoomBriefingRefreshFailed;

  /// No linked notes copy.
  String get noLinkedNotes => _l10n.warRoomNoLinkedNotes;

  /// No strategy review copy.
  String get noReview => _l10n.warRoomNoReview;

  /// Run weekly review action.
  String get runReview => _l10n.warRoomActionRunReview;

  /// In-flight weekly review copy.
  String get runningReview => _l10n.warRoomRunningReview;

  /// Calm failure copy when the review run fails.
  String get reviewFailed => _l10n.warRoomReviewFailed;

  /// Deferred weekly review title (HTTP 202).
  String get reviewDeferredTitle => _l10n.warRoomReviewDeferredTitle;

  /// Calm deferred weekly review explanation.
  String reviewDeferredMessage({int? retryAfterSeconds, String? resetsAt}) {
    final minutes = retryAfterSeconds == null
        ? null
        : (retryAfterSeconds / 60).ceil().clamp(1, 1440);
    if (minutes == null) {
      return _l10n.warRoomReviewDeferredMessage;
    }
    return _l10n.warRoomReviewDeferredMessage2(minutesLabel(minutes));
  }

  /// Deferred quota indicator.
  String quotaUsed(int percent) {
    final digits = _localizeDigits(percent.toString());
    return _l10n.warRoomQuotaUsed(digits);
  }

  /// Retry label for a deferred review.
  String get retryReview => _l10n.warRoomRetryReview;

  /// Review week label (legacy string form).
  String reviewWeek(String weekStart) => _l10n.warRoomReviewWeek(weekStart);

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
  String generatedAt(String formatted) => _l10n.warRoomGeneratedAt(formatted);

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
  String get inspectorEmptyTitle => _l10n.warRoomInspectorEmptyTitle;

  /// Inspector empty message.
  String get inspectorEmptyMessage => _l10n.warRoomInspectorEmptyMessage;

  /// Localized prayer name.
  String prayerName(String key) => switch (key) {
    'fajr' => _l10n.warRoomPrayerName,
    'dhuhr' => _l10n.warRoomPrayerName2,
    'asr' => _l10n.warRoomPrayerName3,
    'maghrib' => _l10n.warRoomPrayerName4,
    'isha' => _l10n.warRoomPrayerName5,
    _ => key,
  };

  /// Localized prayer status label.
  String prayerStatus(String status) => switch (status) {
    'prayed' ||
    'logged' ||
    'completed' ||
    'on_time' ||
    'ontime' ||
    'done' => _l10n.warRoomPrayerStatus,
    'congregation' || 'jamaah' => _l10n.warRoomPrayerStatus2,
    'late' || 'qada' => _l10n.warRoomPrayerStatus3,
    'missed' || 'skipped' => _l10n.warRoomPrayerStatus4,
    'pending' || 'upcoming' => _l10n.warRoomPrayerStatus5,
    _ => _l10n.warRoomPrayerStatus6,
  };

  /// Localized cognitive/focus class label.
  String focusClassLabel(String focusClass) => switch (focusClass) {
    'deep_creative' || 'deep' || 'focused' => _l10n.warRoomFocusClassLabel,
    'operational_work' || 'maintenance' => _l10n.warRoomFocusClassLabel2,
    'drift' || 'distraction' => _l10n.warRoomDriftLabel,
    'light_admin' => _l10n.warRoomFocusClassLabel3,
    'physical_errand' => _l10n.warRoomFocusClassLabel4,
    'social_relational' => _l10n.warRoomFocusClassLabel5,
    'other' => _l10n.warRoomOtherLabel,
    _ => _l10n.warRoomOtherLabel,
  };

  /// Localized ClickUp workspace tag.
  String clickupWorkspaceTag(String? raw) => switch (raw) {
    'career_income' || 'work' || 'Work' => _l10n.warRoomClickupWorkspaceTag,
    'business_mission' ||
    'private' ||
    'Private' => _l10n.warRoomClickupWorkspaceTag2,
    null || '' => _l10n.warRoomClickupWorkspaceTag3,
    _ => _l10n.warRoomClickupWorkspaceTag3,
  };

  /// Localized ClickUp status.
  String clickupStatus(String? raw) => switch (raw) {
    'open' || 'to_do' || 'todo' || 'to do' => _l10n.warRoomClickupStatus,
    'in_progress' ||
    'in progress' ||
    'inprogress' => _l10n.warRoomClickupStatus2,
    'done' || 'completed' => _l10n.warRoomClickupStatus3,
    'closed' => _l10n.warRoomClickupStatus4,
    'review' || 'in_review' => _l10n.warRoomClickupStatus5,
    _ => _l10n.warRoomClickupStatus5,
  };

  /// ClickUp grouping heading: work workspace.
  String get clickupGroupWork => _l10n.warRoomClickupWorkspaceTag;

  /// ClickUp grouping heading: private workspace.
  String get clickupGroupPrivate => _l10n.warRoomClickupGroupPrivate;

  /// ClickUp task due chip (deterministic localized date).
  String clickupDue(DateTime due) {
    final local = due.toLocal();
    return _l10n.warRoomClickupDue(shortDate(local));
  }

  /// ClickUp complete action.
  String get clickupComplete => _l10n.warRoomClickupComplete;

  /// ClickUp focus action.
  String get clickupFocus => _l10n.warRoomClickupFocus;

  /// ClickUp priority label.
  String clickupPriority(int? priority) => switch (priority) {
    1 || 2 => _l10n.warRoomClickupPriority,
    3 => _l10n.warRoomClickupPriority2,
    4 => _l10n.warRoomClickupPriority3,
    _ => '',
  };

  /// Memory note heading alias.
  String get memoryTimelineTitle => _l10n.warRoomMemoryTimeline;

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
    'book' => _l10n.warRoomLinkedNoteTypeToken,
    'course' => _l10n.warRoomLinkedNoteTypeToken2,
    'note' => _l10n.warRoomLinkedNoteTypeToken3,
    'fact' => _l10n.warRoomLinkedNoteTypeToken4,
    'highlight' => _l10n.warRoomLegendHighlight,
    'knowledge' || '' => _l10n.warRoomLinkedNoteTypeToken5,
    'memory' => _l10n.warRoomLinkedNoteTypeToken6,
    'finance' => _l10n.warRoomLinkedNoteTypeToken7,
    'health' || 'health_habits' => _l10n.warRoomLinkedNoteTypeToken8,
    'career' || 'career_income' => _l10n.warRoomLinkedNoteTypeToken9,
    'business' || 'business_mission' => _l10n.warRoomLinkedNoteTypeToken10,
    'spiritual' || 'deen' => _l10n.warRoomLinkedNoteTypeToken11,
    'relationships' => _l10n.warRoomLinkedNoteTypeToken12,
    _ => _l10n.warRoomLinkedNoteTypeToken3,
  };

  /// Localized insight card kind title with safe fallback.
  String reviewCardKind(String? kind, {String? fallbackTitle}) {
    final title = switch (kind) {
      'weekly_scorecard' => _l10n.warRoomReviewCardKind,
      'supervisor_proposal' => _l10n.warRoomReviewCardKind2,
      'mcp_approval' => _l10n.warRoomReviewCardKind3,
      'acquisition_roi' => _l10n.warRoomReviewCardKind4,
      _ => null,
    };
    if (title != null) return title;
    final trimmed = fallbackTitle?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return _l10n.warRoomReviewCardKind5;
  }

  /// Localized proposal source module label.
  String proposalSourceLabel(String module) => switch (module) {
    'finance' => _l10n.warRoomProposalSourceLabel,
    'health' || 'health_habits' => _l10n.warRoomProposalSourceLabel2,
    'career' || 'career_income' => _l10n.warRoomProposalSourceLabel3,
    'business' || 'business_mission' => _l10n.warRoomProposalSourceLabel4,
    'knowledge' => _l10n.warRoomProposalSourceLabel5,
    'spiritual' || 'deen' => _l10n.warRoomProposalSourceLabel6,
    'relationships' => _l10n.warRoomProposalSourceLabel7,
    'horizon' || 'calendar' => _l10n.warRoomCalendarLayerLabel,
    _ => _l10n.warRoomProposalSourceLabel8,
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
