/// Thin Dart seam over the Pigeon `MacTelemetryService` host (TASK-106).
///
/// Off macOS (Android/iOS fast loop, widget tests, goldens) the Pigeon
/// channel is absent: every call degrades to a safe no-op so the popover
/// renders identically everywhere (Doc 01 §5 cross-platform parity).
library;

import 'package:native_bridge/native_bridge.dart';

/// The native daemon capabilities the popover needs.
abstract interface class NativeTelemetryHost {
  /// Number of 1-minute blocks waiting in the daemon's SQLite buffer.
  Future<int> pendingSessionCount();

  /// Pushes the Menu Bar pill status snapshot JSON to the native side.
  Future<void> updateStatusSnapshot(String statusJson);

  /// Supplies the JWT + device id the daemon flushes with.
  Future<void> updateSessionToken(String token, String deviceId);

  /// Brings the main Flutter window to the front (Empty-state CTA).
  Future<void> showMainWindow();
}

/// Production host backed by the generated Pigeon bindings.
class PigeonNativeTelemetryHost implements NativeTelemetryHost {
  /// Creates the host.
  const PigeonNativeTelemetryHost();

  @override
  Future<int> pendingSessionCount() async {
    try {
      return await MacTelemetryService().pendingSessionCount();
    } on Object {
      return 0;
    }
  }

  @override
  Future<void> updateStatusSnapshot(String statusJson) async {
    try {
      await MacTelemetryService().updateStatusSnapshot(statusJson);
    } on Object {
      // No native host on this platform; the pill is macOS-only.
    }
  }

  @override
  Future<void> updateSessionToken(String token, String deviceId) async {
    try {
      await MacTelemetryService().updateSessionToken(token, deviceId);
    } on Object {
      // No native host on this platform; the daemon is macOS-only.
    }
  }

  @override
  Future<void> showMainWindow() async {
    try {
      await MacTelemetryService().showMainWindow();
    } on Object {
      // No native host on this platform; the window is macOS-only.
    }
  }
}
