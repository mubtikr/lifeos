// Pigeon contract: iOS Screen Time Focus Shield + Laser Mode bypass channels
// (Doc 07 §3.2-6, Doc 02 §2.2–2.3, Doc 01 §5-19, TASK-105).
//
// Clean Android-ready abstraction: the four Doc 07 §3.2-6 methods are
// implemented verbatim; the two TASK-105 additions that follow the same
// documented extension pattern as TASK-104's `drainPendingIntents` are:
//
// * `drainPendingBypassRequests()` — the system-invoked ShieldAction
//   extension cannot present interactive UI, so its muted "Emergency 5-Min
//   Unlock" button records a pending request in the App Group and the app
//   drains it when it opens the bypass flow (Doc 01 §5-19.2, Doc 02 §2.3).
// * `presentShieldSelectionPicker()` — on iOS `ApplicationToken` /
//   `WebDomainToken` values can only come from `FamilyActivityPicker`
//   (FamilyControls exposes no bundle-id/domain initializer); on Android the
//   host can return true immediately because UsageStats package names are
//   plain strings.
//
// The Swift host lives in client/apps/lifeos_app/ios/FocusShieldExtensions/
// and is compiled into the Runner target like HealthBridge and
// LifeOSWidgets. The shield extensions themselves live beside it.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/generated/focus_shield_service.g.dart',
    swiftOut: '../../apps/lifeos_app/ios/FocusShieldExtensions/Generated/FocusShieldService.g.swift',
    // Distinct error class name: Runner already compiles the
    // BiometricHealthService + WidgetLiveActivityService generated Swift
    // files in the same module, and Pigeon emits one top-level error class
    // per generated file.
    swiftOptions: SwiftOptions(errorClassName: 'FocusShieldError'),
  ),
)
/// Focus Shield bridge (Doc 07 §3.2-6, TASK-105).
@HostApi()
abstract class FocusShieldService {
  /// Requests FamilyControls `.individual` authorization and returns whether
  /// the user approved it.
  @async
  bool requestAuthorization();

  /// Shields the selected applications and web domains while Laser Mode runs
  /// in [mode] (`standard`, `deep_lock` or `research` — `laser_sessions.mode`).
  @async
  void applyShield(List<String> bundleIds, List<String> domains, String mode);

  /// Removes the shield (Laser session ended or paused).
  @async
  void clearShield();

  /// Clears the shield for [minutes] and auto-reapplies it on expiry.
  /// [reason] is one of `family`, `urgent_work`, `financial`,
  /// `boredom_bypass` (Doc 02 §2.3 channel C).
  @async
  void grantEmergencyPass(int minutes, String reason);

  /// Returns and clears the pending bypass requests recorded by the shield
  /// action extension (each entry is a JSON object with `requestedAtIso`).
  @async
  List<String> drainPendingBypassRequests();

  /// Presents the system FamilyActivityPicker (iOS) and persists the chosen
  /// selection for the shield; returns whether a selection is stored.
  @async
  bool presentShieldSelectionPicker();
}
