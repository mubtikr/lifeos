import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which host platform the app is running on, and the capability matrix that
/// follows from it (Doc 09 v3.8 — Platform Differentiation Rule, app-wide law).
///
/// Every feature-availability decision and every screen asks this service
/// instead of branching on `Platform`/`defaultTargetPlatform` directly:
/// - macOS is the **desktop companion**: pairing-QR display
///   (pairing-as-sign-in), keyboard shortcuts, menu-bar companion, hover
///   states, multi-column layouts.
/// - iOS/Android are **mobile**: camera QR scanning ("Pair a Mac"), touch
///   gestures, haptics, edge-swipe back.
/// - Windows is a **desktop target** (Doc 09 v3.9): it gets the shared core
///   in a desktop layout (rail navigation, bounded content columns) while
///   every Apple-only feature (pairing QR, menu-bar companion, keyboard
///   shortcuts) and every mobile-only feature (camera scan, haptics,
///   edge-swipe) stays hidden.
class PlatformCapabilities {
  /// Creates the matrix for [platform].
  const PlatformCapabilities({required this.platform});

  /// The compile-time target the app was built for.
  final TargetPlatform platform;

  /// True on the macOS desktop companion.
  bool get isMacCompanion => platform == TargetPlatform.macOS;

  /// True on the Windows desktop target (shared core, no Apple-only features).
  bool get isWindowsDesktop => platform == TargetPlatform.windows;

  /// True on desktop-class layouts (macOS companion + Windows desktop).
  bool get isDesktop => isMacCompanion || isWindowsDesktop;

  /// True on the phone form factors (iOS / Android).
  bool get isMobile =>
      platform == TargetPlatform.iOS || platform == TargetPlatform.android;

  /// Mac only: displays the pairing QR — pairing is the Mac's sign-in method.
  bool get canDisplayPairingQr => isMacCompanion;

  /// Mobile only: scans the Mac's QR from "Pair a Mac".
  bool get canScanPairingQr => isMobile;

  /// Mac only: ⌘K palette / ⌘⇧Space quick capture.
  bool get canUseKeyboardShortcuts => isMacCompanion;

  /// Mobile only: touch gestures, haptics, edge-swipe back.
  bool get canUseTouchHaptics => isMobile;

  /// iOS only: the Apple EventKit calendar bridge (Pigeon
  /// `CalendarWriteService`, TASK-205B) ships in the iOS Runner host. The
  /// macOS EventKit host is a recorded follow-up, so the CTA stays hidden
  /// there until it registers a host (Doc 09 v3.8 platform gating).
  bool get canUseAppleCalendar => platform == TargetPlatform.iOS;

  /// The backend `platform` value for device registration / pairing.
  String get registrationPlatform => switch (platform) {
    TargetPlatform.macOS => 'macos',
    TargetPlatform.windows => 'windows',
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    _ => 'ios',
  };
}

/// The live capability matrix for the running build.
///
/// Tests and goldens override this provider to render a given platform
/// (e.g. `PlatformCapabilities(platform: TargetPlatform.macOS)`).
final platformCapabilitiesProvider = Provider<PlatformCapabilities>(
  (ref) => PlatformCapabilities(platform: defaultTargetPlatform),
);
