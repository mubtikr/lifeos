/// Cross-device Laser Sync controller (TASK-107 AC1).
///
/// Consumes server-originated `laser.sync` envelopes from `/api/v1/ws` and
/// converges the local Focus Shield on them: active → `startShield`, paused
/// or completed → `stopShield`. Also owns the explicit start/complete/prayer
/// verbs. Failures stay calm and never throw into the widget tree.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/domain/laser_sync_event.dart';

/// The observable cross-device Laser sync state (5-state matrix).
sealed class LaserSyncState {
  /// Creates a state.
  const LaserSyncState();
}

/// Initial subscription loading state (Loading face).
final class LaserSyncLoading extends LaserSyncState {
  /// Creates the loading state.
  const LaserSyncLoading();
}

/// No remote Laser session is active (Empty face).
final class LaserSyncIdle extends LaserSyncState {
  /// Creates the idle state.
  const LaserSyncIdle();
}

/// A remote/Mac-initiated Laser session is active (Populated face).
final class LaserSyncActive extends LaserSyncState {
  /// Creates the active state.
  const LaserSyncActive({required this.sessionId, required this.mode});

  /// Server session id.
  final String sessionId;

  /// `standard`, `deep_lock` or `research`.
  final String mode;
}

/// The active session paused cleanly for Adhan (Populated, paused variant).
final class LaserSyncPausedForPrayer extends LaserSyncState {
  /// Creates the paused state.
  const LaserSyncPausedForPrayer({required this.sessionId, required this.mode});

  /// Server session id.
  final String sessionId;

  /// Mode the session will resume with.
  final String mode;
}

/// The socket dropped; the last known state is shown muted (Offline face).
final class LaserSyncOffline extends LaserSyncState {
  /// Creates the offline state around the last known state.
  const LaserSyncOffline(this.lastKnown);

  /// Last known state before disconnect.
  final LaserSyncState lastKnown;
}

/// A verb call failed in a calm, retryable way (Error face).
final class LaserSyncError extends LaserSyncState {
  /// Creates the error state.
  const LaserSyncError(this.failure);

  /// Why the call failed.
  final GatewayFailure failure;
}

/// Owns the Laser sync state and drives the local Focus Shield.
class LaserSyncController extends Notifier<LaserSyncState> {
  @override
  LaserSyncState build() => const LaserSyncLoading();

  LaserSyncGateway get _gateway => ref.read(laserSyncGatewayProvider);

  /// Marks the socket as connected and idle once the subscription starts.
  void markConnected() {
    if (state is LaserSyncLoading || state is LaserSyncOffline) {
      final previous = state;
      state = previous is LaserSyncOffline
          ? previous.lastKnown
          : const LaserSyncIdle();
    }
  }

  /// Marks the socket as dropped while keeping the last known state visible.
  void markOffline() {
    if (state is LaserSyncActive || state is LaserSyncPausedForPrayer) {
      state = LaserSyncOffline(state);
    }
  }

  /// Applies one server-originated `laser.sync` transition to the shield.
  Future<void> handleRemoteEvent(LaserSyncEvent event) async {
    final shield = ref.read(focusShieldControllerProvider.notifier);
    if (event.active) {
      state = LaserSyncActive(sessionId: event.sessionId, mode: event.mode);
      await shield.startShield(mode: event.mode);
      return;
    }
    if (event.isPrayerPause) {
      state = LaserSyncPausedForPrayer(
        sessionId: event.sessionId,
        mode: event.mode,
      );
    } else {
      state = const LaserSyncIdle();
    }
    await shield.stopShield();
  }

  /// Explicitly starts a remote-synced session (e.g. Resume Highlight).
  Future<bool> startRemote({String mode = 'standard'}) async {
    try {
      final active = await _gateway.startLaser(mode: mode);
      if (active) {
        state = LaserSyncActive(sessionId: '', mode: mode);
      }
      return active;
    } on GatewayNetwork {
      state = const LaserSyncOffline(LaserSyncIdle());
      return false;
    } on GatewayFailure catch (failure) {
      state = LaserSyncError(failure);
      return false;
    }
  }

  /// Completes the active session.
  Future<bool> completeRemote() async {
    try {
      final active = await _gateway.completeLaser();
      if (!active) {
        state = const LaserSyncIdle();
        await ref.read(focusShieldControllerProvider.notifier).stopShield();
      }
      return !active;
    } on GatewayNetwork {
      state = const LaserSyncOffline(LaserSyncIdle());
      return false;
    } on GatewayFailure catch (failure) {
      state = LaserSyncError(failure);
      return false;
    }
  }

  /// Pauses cleanly at Adhan (no bypass penalty).
  Future<bool> prayerPauseRemote() async {
    try {
      await _gateway.prayerPauseLaser();
      return true;
    } on GatewayFailure {
      return false;
    }
  }
}

/// The cross-device Laser sync controller provider.
final laserSyncControllerProvider =
    NotifierProvider<LaserSyncController, LaserSyncState>(
      LaserSyncController.new,
    );
