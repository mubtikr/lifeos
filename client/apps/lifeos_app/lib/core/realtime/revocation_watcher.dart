import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/realtime/lifeos_realtime.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';

/// Watches the signed-in account's realtime channel for `device.revoked`
/// (TASK-010 Edit 1): when the phone revokes this Mac from Settings → Devices,
/// the Mac clears its tokens and returns to the QR sign-in screen in real time.
///
/// Only builds that were signed in by pairing listen — a phone never stores a
/// paired device id, so it is unaffected by its own revocation events.
final revocationWatcherProvider = Provider<void>((ref) {
  StreamSubscription<DeviceRevoked>? subscription;

  void stop() {
    subscription?.cancel();
    subscription = null;
  }

  ref.onDispose(stop);
  ref.listen(authControllerProvider, (previous, next) {
    final signedIn = next.value?.isSignedIn ?? false;
    if (!signedIn) {
      stop();
      return;
    }
    if (subscription != null) return;
    final session = ref.read(authSessionProvider);
    unawaited(() async {
      try {
        final paired = await session.pairedDeviceId();
        if (paired == null) return;
        final tokens = await session.read();
        if (tokens == null) return;
        subscription = ref
            .read(userRealtimeProvider)
            .revokedDevices(tokens.accessToken)
            .listen((event) async {
              try {
                await ref
                    .read(authControllerProvider.notifier)
                    .handleDeviceRevoked(event.deviceId);
              } on Object {
                // A dropped socket or unreachable Keychain never crashes.
              }
            });
      } on Object {
        // No Keychain (test hosts / locked store): simply no watcher.
      }
    }());
  }, fireImmediately: true);
});
