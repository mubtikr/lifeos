/// Shared bilingual copy for the AI Calendar Supervisor surfaces (TASK-502;
/// migrated to the shared ARB layer by T-P6-02).
///
/// Compatibility wrapper: call sites keep using [SupervisorStrings.of]; copy
/// and ICU plurals live in `lib/l10n/app_en.arb` / `app_ar.arb`. Layout-only
/// helpers (`slotLabel`, `clock`, `weekdayShort`) stay here.
library;

import 'package:lifeos_app/core/l10n/l10n_bidi.dart';
import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Supervisor copy in both supported languages.
class SupervisorStrings {
  const SupervisorStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory SupervisorStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return SupervisorStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  // ------------------------------------------------------------- Sheet copy

  /// Sheet header title.
  String get sheetTitle => _l10n.supervisorSheetTitle;

  /// Card position indicator ("1 of 3").
  String proposalPosition(int index, int total) =>
      _l10n.supervisorProposalPosition(index, total);

  /// Primary approve CTA (the viewport's single Dawn Gold button).
  String get approveAndAdd => _l10n.supervisorApproveAndAdd;

  /// Shift-time action label.
  String get shiftTime => _l10n.supervisorShiftTime;

  /// Compact approve label for plan rows and the War Room queue row.
  String get approve => _l10n.supervisorApprove;

  /// Compact shift label for the War Room queue row.
  String get shiftShort => _l10n.supervisorShiftShort;

  /// Dismiss action label.
  String get dismiss => _l10n.supervisorDismiss;

  /// Sheet close label.
  String get close => _l10n.supervisorClose;

  /// Calm copy when an approve / shift / dismiss call fails.
  String get actionFailed => _l10n.supervisorActionFailed;

  /// Loading caption above the shimmer skeleton.
  String get loadingCaption => _l10n.supervisorLoadingCaption;

  /// Empty face title (Doc 01 §8-9.2).
  String get emptyTitle => _l10n.supervisorEmptyTitle;

  /// Empty face guidance.
  String get emptyMessage => _l10n.supervisorEmptyMessage;

  /// Empty face CTA.
  String get rebalanceCta => _l10n.supervisorRebalanceCta;

  /// Quiet 1-tap rebalance action (sheet header + War Room queue header).
  String get rebalanceQuick => _l10n.supervisorRebalanceQuick;

  /// Rebalance plan view title.
  String get rebalancePlanTitle => _l10n.supervisorRebalancePlanTitle;

  /// Calm copy when the rebalance endpoint reports nothing to move.
  String get rebalanceNone => _l10n.supervisorRebalanceNone;

  /// Fallback trigger copy when the API returns no reason.
  String get rebalanceTriggeredDefault =>
      _l10n.supervisorRebalanceTriggeredDefault;

  /// Plan view guidance.
  String get rebalanceShiftHint => _l10n.supervisorRebalanceShiftHint;

  /// Quiet failure copy when a rebalance request fails.
  String get rebalanceFailed => _l10n.supervisorRebalanceFailed;

  /// Quiet action returning from the plan view to the proposal stack.
  String get backToProposals => _l10n.supervisorBackToProposals;

  /// Offline/Cached banner copy.
  String get offlineBanner => _l10n.supervisorOfflineBanner;

  /// Error face title (calm, no status codes).
  String get errorTitle => _l10n.supervisorErrorTitle;

  /// Error face message.
  String get errorMessage => _l10n.supervisorErrorMessage;

  /// Retry label.
  String get retry => _l10n.supervisorRetry;

  /// Heading for the ranked alternative slots attached to a proposal.
  String get alternativeSlots => _l10n.supervisorAlternativeSlots;

  /// Accessible hint that a proposed slot overlaps another event.
  String get conflictNotice => _l10n.supervisorConflictNotice;

  /// Explanation when no writable calendar is connected.
  String get noCalendarNotice => _l10n.supervisorNoCalendarNotice;

  /// CTA that opens the calendar connectors settings.
  String get connectCalendar => _l10n.supervisorConnectCalendar;

  /// Calm confirmation after shifting a proposal to its next slot.
  String get shiftedToNextSlot => _l10n.supervisorShiftedToNextSlot;

  /// Quiet action to undo the last optimistic change when the backend
  /// rejected it (the queue restores the previous proposal automatically).
  String get changeReverted => _l10n.supervisorChangeReverted;

  /// Semantics label announcing that a proposal action is in flight.
  String get actionInFlight => _l10n.supervisorActionInFlight;

  // --------------------------------------------------- Today Home banner

  /// Supervisor summary row inside the collapsible triage banner.
  String supervisorSummary(int count) => _l10n.supervisorSummary(count);

  // ------------------------------------------------ Future Self chat card

  /// Quiet row on an unbound coach card that opens the triage sheet.
  String get reviewInToday => _l10n.supervisorReviewInToday;

  // ------------------------------------------------------- War Room queue

  /// War Room inspector queue card title.
  String get queueTitle => _l10n.supervisorQueueTitle;

  /// Calm empty line when no proposal is waiting.
  String get queueEmpty => _l10n.supervisorQueueEmpty;

  // ------------------------------------------------------ Canvas proposed

  /// Heading above the proposed-slot chips on the War Room day timeline.
  String get canvasProposedLabel => _l10n.supervisorCanvasProposedLabel;

  /// Semantics label for an approved (scheduled) chip.
  String get canvasApprovedSemantics => _l10n.supervisorCanvasApprovedSemantics;

  /// Semantics label for a pending chip.
  String get canvasPendingSemantics => _l10n.supervisorCanvasPendingSemantics;

  // ------------------------------------------------------------- Rationale

  /// Clear rationale copy: the backend's rationale verbatim when present,
  /// otherwise a localized fallback keyed by the cognitive profile
  /// (Doc 02 §2.4.14 — never raw field codes).
  String rationaleCopy({String? rationale, String? cognitiveProfile}) {
    final backend = rationale?.trim();
    if (backend != null && backend.isNotEmpty) return backend;
    return switch (cognitiveProfile) {
      'deep_creative' => _l10n.supervisorRationaleDeepCreative,
      'operational_work' => _l10n.supervisorRationaleOperationalWork,
      'light_admin' => _l10n.supervisorRationaleLightAdmin,
      'physical_errand' => _l10n.supervisorRationalePhysicalErrand,
      'social_relational' => _l10n.supervisorRationaleSocialRelational,
      _ => _l10n.supervisorRationaleFallback,
    };
  }

  // ----------------------------------------------------------- Slot label

  /// Formats the proposed slot in local time as `Thu 16:15–17:15` with a
  /// localized weekday (rendered through `LifeOsTabularText`). The clock range
  /// is wrapped in a left-to-right isolate so RTL Arabic keeps `start–end`
  /// visual order.
  String slotLabel(DateTime start, DateTime end) {
    final from = start.toLocal();
    final to = end.toLocal();
    return '${weekdayShort(from.weekday)} '
        '${ltrIsolate('${clock(from)}–${clock(to)}')}';
  }

  /// 24-hour clock label (`HH:mm`).
  String clock(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.hour)}:${two(value.minute)}';
  }

  /// Localized short weekday name (1 = Monday .. 7 = Sunday).
  String weekdayShort(int weekday) {
    const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const ar = ['إث', 'ثل', 'أر', 'خم', 'جم', 'سب', 'أح'];
    final index = weekday - 1;
    if (index < 0 || index > 6) return '';
    return isArabic ? ar[index] : en[index];
  }
}
