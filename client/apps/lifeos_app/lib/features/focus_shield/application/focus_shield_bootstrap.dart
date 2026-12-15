import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/realtime/lifeos_realtime.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/laser_sync_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/prayer_auto_pause_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/laser_sync_event.dart';
import 'package:lifeos_app/features/focus_shield/presentation/bypass_flow_screen.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/laser_live_activity_controller.dart';

/// Drains the pending bypass requests recorded by the ShieldAction extension
/// and reports whether the bypass flow should open.
Future<bool> drainOpensBypassFlow(FocusShieldHost host) async =>
    (await host.drainPendingBypassRequests()).isNotEmpty;

/// App-level Focus Shield bootstrap, watched from `LifeOsApp` (the same
/// side-effect pattern as `revocationWatcherProvider`).
///
/// * requests FamilyControls authorization once;
/// * mirrors local Laser Mode start/stop to the native shield (AC1);
/// * drains the shield action's pending bypass requests and opens the bypass
///   flow so the mandatory reason category is chosen (AC2);
/// * subscribes to server-originated `laser.sync` envelopes so a Mac-initiated
///   start/pause/completion converges the iOS shield (TASK-107 AC1);
/// * schedules the clean Adhan Prayer Auto-Pause (TASK-107 AC2).
final focusShieldBootstrapProvider = Provider<void>((ref) {
  final controller = ref.read(focusShieldControllerProvider.notifier);
  final host = ref.read(focusShieldHostProvider);
  final supported = ref.read(focusShieldSupportedProvider);

  Future<void> drainAndOpen() async {
    try {
      if (!await drainOpensBypassFlow(host)) return;
      final router = ref.read(appRouterProvider);
      if (router.state.matchedLocation != BypassFlowScreen.routePath) {
        unawaited(router.push(BypassFlowScreen.routePath));
      }
    } on Object {
      // A missing router/host never crashes startup (calm failure).
    }
  }

  // Deferred: a provider may not modify another provider's state while it is
  // still building (Riverpod's initialization rule).
  unawaited(Future<void>.microtask(controller.initialize));

  if (supported) {
    unawaited(drainAndOpen());
    // During Laser the app is normally backgrounded: the shield action writes
    // a pending bypass request while backgrounded, so drain again whenever
    // the app resumes — not only on cold start.
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(drainAndOpen()),
    );
    ref.onDispose(lifecycle.dispose);
  }

  ref.listen(laserLiveActivityProvider, (previous, next) {
    if (!supported) return;
    if (next is LaserLiveActive && !next.paused) {
      unawaited(controller.startShield());
    } else if (previous is LaserLiveActive) {
      unawaited(controller.stopShield());
    }
  });

  // --- TASK-107: cross-device laser.sync subscription ---
  StreamSubscription<Map<String, dynamic>>? laserSub;
  void stopLaserSync() {
    laserSub?.cancel();
    laserSub = null;
  }

  ref.onDispose(stopLaserSync);
  ref.listen(authControllerProvider, (previous, next) {
    final signedIn = next.value?.isSignedIn ?? false;
    if (!signedIn) {
      stopLaserSync();
      return;
    }
    if (laserSub != null) return;
    final session = ref.read(authSessionProvider);
    unawaited(() async {
      try {
        final tokens = await session.read();
        if (tokens == null) return;
        final sync = ref.read(laserSyncControllerProvider.notifier)
          ..markConnected();
        laserSub = ref
            .read(userRealtimeEventsProvider)
            .envelopes(tokens.accessToken)
            .listen(
              (envelope) {
                final event = LaserSyncEvent.tryParse(envelope);
                if (event != null) {
                  unawaited(sync.handleRemoteEvent(event));
                }
              },
              onError: (Object _) => sync.markOffline(),
            );
      } on Object {
        // No Keychain (test hosts / locked store): no realtime subscription.
      }
    }());
  }, fireImmediately: true);

  // --- TASK-107: Prayer Auto-Pause at Adhan (foreground fast path; the
  // server Adhan job is authoritative while the app is backgrounded) ---
  Timer? prayerTimer;
  String? syncedPrayerCity;
  void schedulePrayerAutoPause() {
    prayerTimer?.cancel();
    final state = ref.read(prayerHorizonProvider).value;
    if (state is! PrayerHorizonPopulated) return;
    final city = state.snapshot.city;
    if (syncedPrayerCity != city.id) {
      syncedPrayerCity = city.id;
      unawaited(
        ref
            .read(laserSyncGatewayProvider)
            .setPrayerAutoPauseLocation(
              latitude: city.latitude,
              longitude: city.longitude,
              utcOffsetSeconds: city.utcOffsetSeconds,
            )
            .catchError((Object _) {
              // Offline/city sync failure is calm; retried on next horizon.
              syncedPrayerCity = null;
            }),
      );
    }
    final now = DateTime.now();
    final adhan = nextAdhan(state.snapshot, now);
    if (adhan == null) return;
    final delay = adhan.difference(now);
    if (delay.isNegative) return;
    prayerTimer = Timer(delay, () {
      unawaited(
        ref.read(prayerAutoPauseControllerProvider).onAdhan().then((_) {
          if (ref.mounted) schedulePrayerAutoPause();
        }),
      );
    });
  }

  ref.listen(prayerHorizonProvider, (_, _) => schedulePrayerAutoPause());
  unawaited(
    Future<void>.microtask(() {
      if (ref.mounted) schedulePrayerAutoPause();
    }),
  );
  ref.onDispose(() {
    prayerTimer?.cancel();
  });
});
