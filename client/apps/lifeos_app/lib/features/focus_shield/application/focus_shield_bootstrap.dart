import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/router/app_router.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/presentation/bypass_flow_screen.dart';
import 'package:lifeos_app/features/today/application/laser_live_activity_controller.dart';

/// Drains the pending bypass requests recorded by the ShieldAction extension
/// and reports whether the bypass flow should open.
Future<bool> drainOpensBypassFlow(FocusShieldHost host) async =>
    (await host.drainPendingBypassRequests()).isNotEmpty;

/// App-level Focus Shield bootstrap, watched from `LifeOsApp` (the same
/// side-effect pattern as `revocationWatcherProvider`).
///
/// * requests FamilyControls authorization once;
/// * mirrors Laser Mode start/stop to the native shield (AC1);
/// * drains the shield action's pending bypass requests and opens the bypass
///   flow so the mandatory reason category is chosen (AC2).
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
});
