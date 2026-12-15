import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/laser_sync_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';
import 'package:lifeos_app/features/focus_shield/domain/laser_sync_event.dart';

import 'task105_support.dart';

class _FakeLaserSyncGateway implements LaserSyncGateway {
  bool prayerEnabled = true;
  bool startResult = true;
  bool completeResult = false;
  bool prayerPauseResult = true;
  Object? failure;
  int startCalls = 0;
  int completeCalls = 0;
  int prayerPauseCalls = 0;

  @override
  Future<bool> startLaser({String mode = 'standard'}) async {
    startCalls += 1;
    if (failure != null) return Future<bool>.error(failure!);
    return startResult;
  }

  @override
  Future<bool> completeLaser() async {
    completeCalls += 1;
    if (failure != null) return Future<bool>.error(failure!);
    return completeResult;
  }

  @override
  Future<bool> prayerPauseLaser() async {
    prayerPauseCalls += 1;
    if (failure != null) return Future<bool>.error(failure!);
    return prayerPauseResult;
  }

  @override
  Future<bool> fetchPrayerAutoPause() async => prayerEnabled;

  @override
  Future<bool> setPrayerAutoPause(bool enabled) async {
    prayerEnabled = enabled;
    return enabled;
  }

  @override
  Future<void> setPrayerAutoPauseLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  }) async {}

  @override
  Future<DriftContext> fetchDriftContext() async => const DriftContext(
    highlightIncomplete: true,
    highlightTitle: 'Ship the banner',
    antiVisionExcerpt: 'A doomed Tuesday',
  );
}

void main() {
  late _FakeLaserSyncGateway gateway;
  late FakeFocusShieldHost host;
  late ProviderContainer container;

  setUp(() {
    gateway = _FakeLaserSyncGateway();
    host = FakeFocusShieldHost();
    container = ProviderContainer(
      overrides: [
        laserSyncGatewayProvider.overrideWithValue(gateway),
        focusShieldHostProvider.overrideWithValue(host),
        focusShieldSupportedProvider.overrideWithValue(true),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('applies shield on remote active event', () async {
    final sync = container.read(laserSyncControllerProvider.notifier);
    await sync.handleRemoteEvent(
      const LaserSyncEvent(
        sessionId: 's-1',
        active: true,
        mode: 'deep_lock',
      ),
    );

    final state = container.read(laserSyncControllerProvider);
    expect(state, isA<LaserSyncActive>());
    expect((state as LaserSyncActive).mode, 'deep_lock');
    expect(host.appliedShields, hasLength(1));
    expect(host.appliedShields.single.mode, 'deep_lock');
    expect(
      container.read(focusShieldControllerProvider),
      isA<FocusShieldShielding>(),
    );
  });

  test('releases shield on remote inactive event', () async {
    final sync = container.read(laserSyncControllerProvider.notifier);
    await sync.handleRemoteEvent(
      const LaserSyncEvent(sessionId: 's-1', active: true, mode: 'standard'),
    );
    await sync.handleRemoteEvent(
      const LaserSyncEvent(
        sessionId: 's-1',
        active: false,
        mode: 'standard',
        pauseKind: 'user',
      ),
    );

    expect(container.read(laserSyncControllerProvider), isA<LaserSyncIdle>());
    expect(host.clearCalls, 1);
    expect(
      container.read(focusShieldControllerProvider),
      isA<FocusShieldIdle>(),
    );
  });

  test(
    'prayer pause releases shield and records paused-for-prayer state',
    () async {
      final sync = container.read(laserSyncControllerProvider.notifier);
      await sync.handleRemoteEvent(
        const LaserSyncEvent(sessionId: 's-1', active: true, mode: 'standard'),
      );
      await sync.handleRemoteEvent(
        const LaserSyncEvent(
          sessionId: 's-1',
          active: false,
          mode: 'standard',
          pauseKind: 'prayer',
        ),
      );

      final state = container.read(laserSyncControllerProvider);
      expect(state, isA<LaserSyncPausedForPrayer>());
      expect(host.clearCalls, 1);
    },
  );

  test('ignores malformed and unrelated envelopes', () {
    expect(LaserSyncEvent.tryParse({'type': 'device.revoked'}), isNull);
    expect(
      LaserSyncEvent.tryParse({'type': 'laser.sync', 'payload': 'oops'}),
      isNull,
    );
    expect(
      LaserSyncEvent.tryParse({
        'type': 'laser.sync',
        'payload': {'session_id': 's-1'},
      }),
      isNull,
    );
    final parsed = LaserSyncEvent.tryParse({
      'type': 'laser.sync',
      'payload': {
        'session_id': 's-1',
        'active': true,
        'mode': 'standard',
        'pause_kind': 'prayer',
      },
    });
    expect(parsed?.isPrayerPause, isTrue);
  });

  test('network failure moves to the calm Offline state', () async {
    gateway.failure = const GatewayNetwork();
    final sync = container.read(laserSyncControllerProvider.notifier)
      ..markConnected();
    expect(container.read(laserSyncControllerProvider), isA<LaserSyncIdle>());
    final started = await sync.startRemote();
    expect(started, isFalse);
    expect(
      container.read(laserSyncControllerProvider),
      isA<LaserSyncOffline>(),
    );
  });

  test('completeRemote returns to idle and clears the shield', () async {
    final sync = container.read(laserSyncControllerProvider.notifier);
    await sync.handleRemoteEvent(
      const LaserSyncEvent(sessionId: 's-1', active: true, mode: 'standard'),
    );
    final completed = await sync.completeRemote();
    expect(completed, isTrue);
    expect(gateway.completeCalls, 1);
    expect(container.read(laserSyncControllerProvider), isA<LaserSyncIdle>());
    expect(host.clearCalls, 1);
  });
}
