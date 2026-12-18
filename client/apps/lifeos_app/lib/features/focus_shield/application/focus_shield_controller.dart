/// Focus Shield controller: owns FamilyControls authorization and the shield
/// lifecycle mirrored from Laser Mode (TASK-105 AC1 + AC2).
///
/// Failures stay calm and never throw into the widget tree (Doc 06 §3.2).
library;

import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'focus_shield_controller.g.dart';

/// Owns the shield state and every Pigeon `FocusShieldService` call.
@Riverpod(keepAlive: true)
class FocusShieldController extends _$FocusShieldController {
  @override
  FocusShieldState build() => const FocusShieldInitializing();

  bool _authorized = false;

  FocusShieldHost get _host => ref.read(focusShieldHostProvider);

  bool get _supported => ref.read(focusShieldSupportedProvider);

  /// Calm unsupported state: Disabled on iOS Release builds awaiting Apple's
  /// Family Controls (Distribution) approval, Unavailable everywhere else.
  FocusShieldState get _unsupportedState =>
      ref.read(focusShieldPendingApprovalProvider)
      ? const FocusShieldDisabled()
      : const FocusShieldUnavailable();

  /// Resolves the initial state without prompting: off iOS the shield
  /// degrades to the calm Unavailable state (Disabled on iOS Release builds
  /// while the distribution entitlement is pending); on iOS the
  /// FamilyControls permission is requested contextually on first use
  /// (Doc 01 §9.1 progressive permissions — never at app launch).
  Future<void> initialize() async {
    state = _supported ? const FocusShieldIdle() : _unsupportedState;
  }

  /// Requests FamilyControls `.individual` authorization once, on the first
  /// user action that needs the shield.
  Future<bool> _ensureAuthorized() async {
    if (_authorized) {
      return true;
    }
    final granted = await _host.requestAuthorization();
    _authorized = granted;
    if (!granted) {
      state = const FocusShieldNotAuthorized();
    }
    return granted;
  }

  /// Applies the shield when Laser Mode starts (AC1).
  Future<bool> startShield({
    List<String> bundleIds = const [],
    List<String> domains = const [],
    String mode = 'standard',
  }) async {
    if (!_supported) {
      state = _unsupportedState;
      return false;
    }
    if (!await _ensureAuthorized()) {
      return false;
    }
    final applied = await _host.applyShield(
      bundleIds: bundleIds,
      domains: domains,
      mode: mode,
    );
    if (applied) {
      state = FocusShieldShielding(mode: mode);
    }
    return applied;
  }

  /// Clears the shield when the Laser session ends or pauses.
  Future<bool> stopShield() async {
    if (!_supported) {
      // No native clear while the shield is disabled/unavailable: the host
      // call would reach Screen Time APIs without the entitlement.
      state = _unsupportedState;
      return true;
    }
    final cleared = await _host.clearShield();
    if (!cleared) {
      return false;
    }
    state = _supported ? const FocusShieldIdle() : _unsupportedState;
    return true;
  }

  /// Clears the shield for five minutes and schedules the automatic
  /// re-apply (AC2).
  Future<bool> grantEmergencyPass(
    BypassReason reason, {
    required DateTime now,
  }) async {
    if (!_supported) {
      state = _unsupportedState;
      return false;
    }
    final granted = await _host.grantEmergencyPass(
      minutes: emergencyPassDuration.inMinutes,
      reason: reason.wireCode,
    );
    if (!granted) {
      return false;
    }
    state = FocusShieldEmergencyActive(
      until: now.add(emergencyPassDuration),
      reason: reason,
    );
    return true;
  }

  /// Clears the shield after a valid Friction Audit sentence (Channel B).
  ///
  /// The audit replaces the reason category; the shield still returns
  /// automatically after [emergencyPassDuration] so a bypass is never
  /// permanent.
  Future<bool> grantFrictionPass({required DateTime now}) async {
    if (!_supported) {
      state = _unsupportedState;
      return false;
    }
    final granted = await _host.grantEmergencyPass(
      minutes: emergencyPassDuration.inMinutes,
      reason: frictionAuditChannelCode,
    );
    if (!granted) {
      return false;
    }
    state = FocusShieldEmergencyActive(
      until: now.add(emergencyPassDuration),
      reason: null,
    );
    return true;
  }

  /// Presents the native app/domain picker (the only source of iOS tokens).
  Future<bool> pickShieldedApps() async {
    if (!_supported) {
      return false;
    }
    if (!await _ensureAuthorized()) {
      return false;
    }
    return _host.presentShieldSelectionPicker();
  }
}
