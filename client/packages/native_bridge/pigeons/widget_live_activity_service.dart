// Pigeon contract: iOS Lock Screen widgets + Laser Mode Live Activity
// (Doc 07 §3.2-7, Doc 01 §5-14, TASK-104).
//
// The Swift host lives in client/apps/lifeos_app/ios/LifeOSWidgets/ and is
// compiled into the Runner target like HealthBridge. Snapshots travel as
// plain JSON strings written into the App Group container
// (`group.com.lifeos.lifeosApp`) so the WidgetKit extension can decode them
// with Codable without depending on generated Pigeon types — mirroring the
// `updateStatusSnapshot(statusJson)` precedent of MacTelemetryService.
//
// The three Doc 07 §3.2-7 methods are implemented verbatim;
// `drainPendingIntents` is the TASK-104 extension (same pattern as the
// TASK-106 additions to MacTelemetryService) that lets the Flutter controller
// replay Pause/Complete AppIntents written by the widget extension.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/generated/widget_live_activity_service.g.dart',
    swiftOut: '../../apps/lifeos_app/ios/LifeOSWidgets/Generated/WidgetLiveActivityService.g.swift',
    // Distinct error class name: Runner already compiles the
    // BiometricHealthService generated Swift file in the same module, and
    // Pigeon emits one top-level error class per generated file.
    swiftOptions: SwiftOptions(errorClassName: 'WidgetLiveActivityError'),
  ),
)
/// Widget + Live Activity bridge (Doc 07 §3.2-7).
@HostApi()
abstract class WidgetLiveActivityService {
  /// Writes the widget snapshot JSON (schema v1) into the App Group container
  /// and triggers `WidgetCenter.shared.reloadAllTimelines()`.
  @async
  void updateHighlightSnapshot(String snapshotJson);

  /// Starts the Laser Mode Live Activity for [title] ending at [endsAtIso].
  @async
  void startLaserLiveActivity(String title, String endsAtIso);

  /// Ends the Laser Mode Live Activity.
  @async
  void endLaserLiveActivity();

  /// Starts the Fasted Buffer Live Activity (TASK-304B, Doc 07 §6.7-60):
  /// [regimenName] is the logged fasted medication and [safeAtIso] the exact
  /// minute coffee/meal becomes safe.
  @async
  void startRegimenBufferLiveActivity(String regimenName, String safeAtIso);

  /// Ends the Fasted Buffer Live Activity.
  @async
  void endRegimenBufferLiveActivity();

  /// Returns and clears the AppIntents (pause/complete) the widget extension
  /// recorded while the app was in the background.
  @async
  List<String> drainPendingIntents();
}
