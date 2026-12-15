/// Prayer Auto-Pause (TASK-107 AC2; Doc 02 §6.2).
///
/// At Adhan, when the user opted into Prayer Auto-Pause and a Laser session
/// is active, the timer pauses cleanly through `POST /api/v1/laser/prayer-pause`
/// (no bypass penalty). This foreground path is a fast-path only: the
/// backend Adhan job (`auto_pause_at_adhan`) uses the synced prayer location
/// to perform the same clean pause while the app is backgrounded or locked
/// (TASK-107 review fix). The server resumes after up to 20 minutes and the
/// resulting `laser.sync` event reaches every paired device.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/focus_shield/application/laser_sync_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';

/// Decides whether Adhan should trigger a clean Laser pause.
class PrayerAutoPauseController {
  /// Creates the controller with injectable seams (test-friendly).
  const PrayerAutoPauseController({
    required this.isEnabled,
    required this.isLaserActive,
    required this.pauseLaser,
  });

  /// Reads the user's opt-in setting (defaults to false).
  final Future<bool> Function() isEnabled;

  /// True while a remote-synced Laser session is active.
  final bool Function() isLaserActive;

  /// Calls the clean prayer-pause endpoint.
  final Future<bool> Function() pauseLaser;

  /// Runs at Adhan: pauses only when enabled and a session is active.
  Future<bool> onAdhan() async {
    if (!isLaserActive()) return false;
    if (!await isEnabled()) return false;
    return pauseLaser();
  }
}

/// The five daily prayer anchors in chronological order.
const prayerAnchorKeys = <String>['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// The next Adhan instant strictly after [now] for [snapshot], or null when
/// today's windows have all passed (the controller recomputes at midnight).
DateTime? nextAdhan(PrayerHorizonSnapshot snapshot, DateTime now) {
  final times = snapshot.clockTimes;
  DateTime? next;
  for (final key in prayerAnchorKeys) {
    final at = times[key];
    if (at != null && at.isAfter(now) && (next == null || at.isBefore(next))) {
      next = at;
    }
  }
  return next;
}

/// The Prayer Auto-Pause controller over the live providers.
final prayerAutoPauseControllerProvider = Provider<PrayerAutoPauseController>(
  (ref) => PrayerAutoPauseController(
    isEnabled: () => ref.read(laserSyncGatewayProvider).fetchPrayerAutoPause(),
    isLaserActive: () =>
        ref.read(laserSyncControllerProvider) is LaserSyncActive,
    pauseLaser: () =>
        ref.read(laserSyncControllerProvider.notifier).prayerPauseRemote(),
  ),
);
