/// Thin Dart seam over the Pigeon `WidgetLiveActivityService` host (TASK-104).
///
/// Off iOS (Android fast loop, widget tests, goldens) the Pigeon channel is
/// absent: every call degrades to a safe no-op so Today Home renders
/// identically everywhere (Doc 01 §5 cross-platform parity).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:native_bridge/native_bridge.dart';

/// The native widget / Live Activity capabilities Today Home needs.
abstract interface class NativeWidgetHost {
  /// Writes the App Group snapshot JSON and reloads widget timelines.
  Future<void> updateHighlightSnapshot(String snapshotJson);

  /// Starts the Laser Mode Live Activity ending at [endsAtIso].
  Future<void> startLaserLiveActivity(String title, String endsAtIso);

  /// Ends the Laser Mode Live Activity.
  Future<void> endLaserLiveActivity();

  /// Returns and clears the AppIntents queued while the app was backgrounded.
  Future<List<String>> drainPendingIntents();
}

/// Production host backed by the generated Pigeon bindings.
class PigeonNativeWidgetHost implements NativeWidgetHost {
  /// Creates the host.
  const PigeonNativeWidgetHost();

  @override
  Future<void> updateHighlightSnapshot(String snapshotJson) async {
    try {
      await WidgetLiveActivityService().updateHighlightSnapshot(snapshotJson);
    } on Object {
      // No native host on this platform; widgets are iOS-only.
    }
  }

  @override
  Future<void> startLaserLiveActivity(String title, String endsAtIso) async {
    try {
      await WidgetLiveActivityService().startLaserLiveActivity(
        title,
        endsAtIso,
      );
    } on Object {
      // No native host on this platform; Live Activities are iOS-only.
    }
  }

  @override
  Future<void> endLaserLiveActivity() async {
    try {
      await WidgetLiveActivityService().endLaserLiveActivity();
    } on Object {
      // No native host on this platform; Live Activities are iOS-only.
    }
  }

  @override
  Future<List<String>> drainPendingIntents() async {
    try {
      return await WidgetLiveActivityService().drainPendingIntents();
    } on Object {
      return const [];
    }
  }
}

/// The widget host injected into the Laser controller.
final nativeWidgetHostProvider = Provider<NativeWidgetHost>(
  (ref) => const PigeonNativeWidgetHost(),
);
