// Pigeon contract: macOS passive telemetry daemon (Doc 07 §3.2-11, TASK-106).
//
// Host implementation lives in client/apps/lifeos_app/macos/Runner/Telemetry/.
// The four Doc 07 §3.2-11 methods are implemented verbatim; the two
// `update*`/`pendingSessionCount`/`showMainWindow` methods are TASK-106
// extensions letting the Dart shell push the Keychain-held session token and
// the pill's status snapshot (Doc 01 §6A.22).
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/generated/mac_telemetry_service.g.dart',
    swiftOut: '../../apps/lifeos_app/macos/Runner/Telemetry/Generated/MacTelemetryService.g.swift',
  ),
)
/// macOS telemetry daemon bridge (Doc 07 §3.2-11).
@HostApi()
abstract class MacTelemetryService {
  /// Prompts for Accessibility permission; returns whether AX is trusted.
  bool requestAccessibilityPermission();

  /// Starts the 5-second NSWorkspace/Accessibility poller.
  @async
  void startPoller();

  /// Stops the poller (accumulation pauses).
  @async
  void stopPoller();

  /// Flushes buffered 1-minute blocks to `POST /api/v1/telemetry/sessions/batch`.
  ///
  /// The map carries `persisted` and `duplicates` counts.
  @async
  Map<String, Object?> flushBufferedSessions();

  /// Number of 1-minute blocks waiting in the local SQLite buffer.
  @async
  int pendingSessionCount();

  /// Supplies the JWT + device id the flusher authenticates with.
  @async
  void updateSessionToken(String token, String deviceId);

  /// Pushes the Menu Bar pill snapshot (laser/highlight or next prayer).
  @async
  void updateStatusSnapshot(String statusJson);

  /// Brings the main app window to the front (Empty-state CTA).
  @async
  void showMainWindow();

  /// Closes the frontmost browser tab (TASK-107 Drift Interceptor action).
  @async
  bool closeFrontmostBrowserTab();
}
