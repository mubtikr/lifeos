/// The Laser Mode bypass channel flow state (Doc 02 §2.3, TASK-105;
/// T-W4-03 wall-clock thermal + structured locale-aware friction audit).
library;

import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';

/// One step of the bypass flow.
sealed class BypassFlowState {
  /// Creates a state.
  const BypassFlowState();
}

/// Choosing between the three bypass channels A, B and C.
final class BypassChoosingChannel extends BypassFlowState {
  /// Creates the channel-selection step.
  const BypassChoosingChannel();
}

/// Channel A: the 180-second blank thermal-delay timer.
final class BypassThermalDelay extends BypassFlowState {
  /// Creates the thermal-delay step.
  const BypassThermalDelay({
    required this.endsAt,
    required this.remainingSeconds,
  });

  /// When the 180 seconds elapsed (wall clock, background-safe).
  final DateTime endsAt;

  /// Whole seconds still remaining.
  final int remainingSeconds;
}

/// Channel A: the 180 seconds elapsed. The urge passed — the user chooses
/// "Return to focus" (primary) or another way (secondary) instead of looping
/// silently (T-W4-03).
final class BypassThermalDone extends BypassFlowState {
  /// Creates the thermal-complete step.
  const BypassThermalDone();
}

/// Channel B: the structured, locale-aware Intentionality Friction Audit.
final class BypassFrictionAudit extends BypassFlowState {
  /// Creates the friction-audit step.
  const BypassFrictionAudit({
    this.highlight = '',
    this.app = '',
    this.reason = '',
    this.statement = '',
    this.showError = false,
    this.grantFailed = false,
    this.missing = const {},
    this.submitting = false,
  });

  /// Highlight the user is stepping away from (guided field).
  final String highlight;

  /// Application about to be opened (guided field).
  final String app;

  /// The honest reason (guided field).
  final String reason;

  /// Legacy free-text statement (kept for backward-compatible prefill and
  /// tests); validated locale-aware when the guided fields are empty.
  final String statement;

  /// Whether to show the inline validation message.
  final bool showError;

  /// True when the native unlock refused after a valid sentence (calm retry).
  final bool grantFailed;

  /// Which guided fields are still missing.
  final Set<FrictionField> missing;

  /// True while the unlock is in flight.
  final bool submitting;

  /// Returns a copy with the given changes.
  BypassFrictionAudit copyWith({
    String? highlight,
    String? app,
    String? reason,
    String? statement,
    bool? showError,
    bool? grantFailed,
    Set<FrictionField>? missing,
    bool? submitting,
  }) => BypassFrictionAudit(
    highlight: highlight ?? this.highlight,
    app: app ?? this.app,
    reason: reason ?? this.reason,
    statement: statement ?? this.statement,
    showError: showError ?? this.showError,
    grantFailed: grantFailed ?? this.grantFailed,
    missing: missing ?? this.missing,
    submitting: submitting ?? this.submitting,
  );
}

/// Channel C: the mandatory reason category selector.
final class BypassReasonSelection extends BypassFlowState {
  /// Creates the reason-selection step.
  const BypassReasonSelection({
    this.selectedReason,
    this.showError = false,
    this.submitting = false,
  });

  /// The picked reason, if any.
  final BypassReason? selectedReason;

  /// Whether to show the inline validation message.
  final bool showError;

  /// True while the native unlock is in flight.
  final bool submitting;
}

/// The bypass was granted; the shield auto-reapplies at [until].
final class BypassGranted extends BypassFlowState {
  /// Creates the granted step.
  const BypassGranted({
    required this.until,
    this.reason,
    this.channel = 'emergency_pass',
  });

  /// When the shield returns (now + 300 s).
  final DateTime until;

  /// The reason category that was logged (null for the friction audit).
  final BypassReason? reason;

  /// The bypass channel that unlocked (`emergency_pass` / `friction_audit`).
  final String channel;
}

/// The native host refused to schedule the auto-reapply (calm error + retry).
final class BypassGrantFailed extends BypassFlowState {
  /// Creates the failure step.
  const BypassGrantFailed({
    this.reason,
    this.channel = 'emergency_pass',
  });

  /// The reason to retry with (null when the friction audit failed).
  final BypassReason? reason;

  /// The bypass channel whose unlock failed.
  final String channel;
}
