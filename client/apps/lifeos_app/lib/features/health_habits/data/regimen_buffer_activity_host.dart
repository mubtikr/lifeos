/// Thin Dart seam over the Pigeon `WidgetLiveActivityService` host for the
/// Fasted Buffer Live Activity (TASK-304B plan D8, Doc 07 §6.7-60).
///
/// Off iOS (Android fast loop, widget tests, goldens, macOS) the Pigeon
/// channel is absent: every call degrades to a safe no-op so the horizon pill
/// renders identically everywhere (mirrors `NativeWidgetHost`,
/// TASK-104; Doc 01 §5 cross-platform parity, Doc 09 v3.8 gating).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:native_bridge/native_bridge.dart';

/// The native Live Activity surface the fasted-buffer countdown needs.
abstract interface class RegimenBufferActivityHost {
  /// Starts (or replaces) the Fasted Buffer Live Activity ending at [safeAt].
  Future<void> startRegimenBuffer({
    required String regimenName,
    required DateTime safeAt,
  });

  /// Ends the Fasted Buffer Live Activity.
  Future<void> endRegimenBuffer();
}

/// Production host backed by the generated Pigeon bindings.
class PigeonRegimenBufferActivityHost implements RegimenBufferActivityHost {
  /// Creates the host.
  const PigeonRegimenBufferActivityHost();

  @override
  Future<void> startRegimenBuffer({
    required String regimenName,
    required DateTime safeAt,
  }) async {
    try {
      await WidgetLiveActivityService().startRegimenBufferLiveActivity(
        regimenName,
        safeAt.toUtc().toIso8601String(),
      );
    } on Object {
      // No native host on this platform; Live Activities are iOS-only.
    }
  }

  @override
  Future<void> endRegimenBuffer() async {
    try {
      await WidgetLiveActivityService().endRegimenBufferLiveActivity();
    } on Object {
      // No native host on this platform; Live Activities are iOS-only.
    }
  }
}

/// The fasted-buffer Live Activity host injected into the regimen controller.
final regimenBufferActivityHostProvider = Provider<RegimenBufferActivityHost>(
  (ref) => const PigeonRegimenBufferActivityHost(),
);
