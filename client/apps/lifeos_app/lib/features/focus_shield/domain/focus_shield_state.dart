/// Focus Shield lifecycle state (Doc 02 §2.2-11, Doc 01 §5-19, TASK-105).
library;

import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';

/// The observable shield state owned by `FocusShieldController`.
sealed class FocusShieldState {
  /// Creates a state.
  const FocusShieldState();
}

/// FamilyControls authorization is being requested (Loading face).
final class FocusShieldInitializing extends FocusShieldState {
  /// Creates the initializing state.
  const FocusShieldInitializing();
}

/// The platform has no Screen Time shield (off iOS — calm no-op).
final class FocusShieldUnavailable extends FocusShieldState {
  /// Creates the unavailable state.
  const FocusShieldUnavailable();
}

/// This iOS Release build ships without the Family Controls (Distribution)
/// entitlement while Apple reviews the request (TestFlight); the shield is
/// disabled until approval.
final class FocusShieldDisabled extends FocusShieldState {
  /// Creates the disabled state.
  const FocusShieldDisabled();
}

/// The user has not granted FamilyControls authorization yet.
final class FocusShieldNotAuthorized extends FocusShieldState {
  /// Creates the not-authorized state.
  const FocusShieldNotAuthorized();
}

/// Authorized and not currently shielding.
final class FocusShieldIdle extends FocusShieldState {
  /// Creates the idle state.
  const FocusShieldIdle();
}

/// The Laser Mode shield is applied to the selected token sets.
final class FocusShieldShielding extends FocusShieldState {
  /// Creates the shielding state.
  const FocusShieldShielding({this.mode = 'standard'});

  /// The `laser_sessions.mode` value sent to the native host.
  final String mode;
}

/// An Emergency pass cleared the shield until [until].
final class FocusShieldEmergencyActive extends FocusShieldState {
  /// Creates the emergency-active state.
  const FocusShieldEmergencyActive({
    required this.until,
    required this.reason,
  });

  /// When the shield auto-reapplies (now + 300 s).
  final DateTime until;

  /// The reason category chosen for the pass; null when the unlock came
  /// from the Friction Audit rather than the Emergency pass.
  final BypassReason? reason;
}
