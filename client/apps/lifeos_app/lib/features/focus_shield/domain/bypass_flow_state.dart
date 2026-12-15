/// The Laser Mode bypass channel flow state (Doc 02 §2.3, TASK-105).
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

  /// When the 180 seconds elapsed.
  final DateTime endsAt;

  /// Whole seconds still remaining.
  final int remainingSeconds;
}

/// Channel B: the Intentionality Friction Audit statement field.
final class BypassFrictionAudit extends BypassFlowState {
  /// Creates the friction-audit step.
  const BypassFrictionAudit({this.statement = '', this.showError = false});

  /// What the user typed so far.
  final String statement;

  /// Whether to show the inline validation message.
  final bool showError;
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

/// The Emergency pass was granted; the shield auto-reapplies at [until].
final class BypassGranted extends BypassFlowState {
  /// Creates the granted step.
  const BypassGranted({required this.until, required this.reason});

  /// When the shield returns (now + 300 s).
  final DateTime until;

  /// The reason category that was logged.
  final BypassReason reason;
}

/// The native host refused to schedule the auto-reapply (calm error + retry).
final class BypassGrantFailed extends BypassFlowState {
  /// Creates the failure step.
  const BypassGrantFailed({required this.reason});

  /// The reason to retry with.
  final BypassReason reason;
}
