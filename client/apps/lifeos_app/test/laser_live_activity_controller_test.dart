import 'dart:convert';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/laser_live_activity_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/native_widget_host.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';

import 'task103b_support.dart';
import 'task104_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer containerFor({
    required FakeLaserGateway gateway,
    required FakeWidgetHost host,
    HighlightDto? highlight,
  }) {
    final resolved = highlight ?? gateway.highlight;
    return ProviderContainer(
      overrides: [
        timeFocusGatewayProvider.overrideWithValue(gateway),
        nativeWidgetHostProvider.overrideWithValue(host),
        todayHomeProvider.overrideWith(
          () => FakeTodayHome(TodayHomePopulated(highlight: resolved)),
        ),
        prayerHorizonProvider.overrideWith(FixedHorizon.new),
      ],
    );
  }

  test('start requests backend toggle and starts the live activity with '
      'derived endsAt', () async {
    final gateway = FakeLaserGateway();
    final startedAt = DateTime.utc(2026, 12, 12, 14);
    final scheduledEnd = DateTime.utc(2026, 12, 12, 15, 30);
    gateway
      ..highlight = sampleHighlight(
        title: 'Ship the widgets',
        scheduledEnd: scheduledEnd,
      )
      ..toggleResponse = LaserToggleResponse(
        active: true,
        replayed: false,
        session: LaserSessionDto(
          id: '00000000-0000-4000-8000-0000000000aa',
          mode: 'laser',
          startedAt: startedAt.toIso8601String(),
        ),
      );
    final host = FakeWidgetHost();
    final container = containerFor(gateway: gateway, host: host);
    addTearDown(container.dispose);
    await container.read(todayHomeProvider.future);
    await container.read(prayerHorizonProvider.future);

    final notifier = container.read(laserLiveActivityProvider.notifier);
    await notifier.start(now: fixtureNow);

    expect(gateway.toggleCalls, hasLength(1));
    expect(host.starts, hasLength(1));
    expect(host.starts.single.title, 'Ship the widgets');
    expect(host.starts.single.endsAtIso, scheduledEnd.toIso8601String());
    final state = container.read(laserLiveActivityProvider);
    expect(state, isA<LaserLiveActive>());
    final active = state as LaserLiveActive;
    expect(active.endsAt, scheduledEnd);
    expect(active.paused, isFalse);
  });

  test('start falls back to startedAt + 90m when the highlight has no '
      'scheduled end', () async {
    final gateway = FakeLaserGateway();
    final startedAt = DateTime.utc(2026, 12, 12, 13);
    gateway
      ..highlight = sampleHighlight(title: 'Deep work')
      ..toggleResponse = LaserToggleResponse(
        active: true,
        replayed: false,
        session: LaserSessionDto(
          id: '00000000-0000-4000-8000-0000000000aa',
          mode: 'laser',
          startedAt: startedAt.toIso8601String(),
        ),
      );
    final host = FakeWidgetHost();
    final container = containerFor(gateway: gateway, host: host);
    addTearDown(container.dispose);
    await container.read(todayHomeProvider.future);
    await container.read(prayerHorizonProvider.future);

    final notifier = container.read(laserLiveActivityProvider.notifier);
    await notifier.start(now: fixtureNow);

    expect(
      host.starts.single.endsAtIso,
      startedAt.add(const Duration(minutes: 90)).toIso8601String(),
    );
  });

  test('start writes snapshot json carrying title, status, day remaining '
      'and next prayer', () async {
    final gateway = FakeLaserGateway();
    final startedAt = DateTime.utc(2026, 12, 12, 12);
    gateway
      ..highlight = sampleHighlight(title: 'Ship the widgets')
      ..toggleResponse = LaserToggleResponse(
        active: true,
        replayed: false,
        session: LaserSessionDto(
          id: '00000000-0000-4000-8000-0000000000aa',
          mode: 'laser',
          startedAt: startedAt.toIso8601String(),
        ),
      );
    final host = FakeWidgetHost();
    final container = containerFor(gateway: gateway, host: host);
    addTearDown(container.dispose);
    await container.read(todayHomeProvider.future);
    await container.read(prayerHorizonProvider.future);

    final notifier = container.read(laserLiveActivityProvider.notifier);
    await notifier.start(now: fixtureNow);

    final decoded = jsonDecode(host.snapshots.last) as Map<String, dynamic>;
    expect(decoded['schemaVersion'], 1);
    expect(decoded['updatedAtIso'], fixtureNow.toUtc().toIso8601String());
    final highlight = decoded['highlight'] as Map<String, dynamic>;
    expect(highlight['title'], 'Ship the widgets');
    expect(highlight['status'], 'locked');
    expect(decoded['dayRemainingPercent'], isA<num>());
    final nextPrayer = decoded['nextPrayer'] as Map<String, dynamic>;
    expect(nextPrayer['name'], isA<String>());
    expect(
      DateTime.parse(nextPrayer['startsAtIso'] as String).isAfter(fixtureNow),
      isTrue,
    );
    final laser = decoded['laser'] as Map<String, dynamic>;
    expect(laser['title'], 'Ship the widgets');
    expect(laser['paused'], isFalse);
    expect(
      DateTime.parse(laser['endsAtIso'] as String),
      DateTime.parse(laser['startedAtIso'] as String)
          .add(const Duration(minutes: 90)),
    );
  });

  test('start with inactive toggle ends the live activity and clears laser '
      'state', () async {
    final gateway = FakeLaserGateway()
      ..toggleResponse = LaserToggleResponse(
        active: false,
        replayed: false,
        session: LaserSessionDto(
          id: '00000000-0000-4000-8000-0000000000aa',
          mode: 'laser',
          startedAt: '2026-12-12T14:00:00.000Z',
        ),
      );
    final host = FakeWidgetHost();
    final container = containerFor(gateway: gateway, host: host);
    addTearDown(container.dispose);
    await container.read(todayHomeProvider.future);
    await container.read(prayerHorizonProvider.future);

    final notifier = container.read(laserLiveActivityProvider.notifier);
    await notifier.start(now: fixtureNow);

    expect(host.endCalls, 1);
    expect(container.read(laserLiveActivityProvider), isA<LaserLiveIdle>());
    final decoded = jsonDecode(host.snapshots.last) as Map<String, dynamic>;
    expect(decoded.containsKey('laser'), isFalse);
  });

  test(
    'replayPendingIntents replays pause as toggle and marks state paused',
    () async {
      final gateway = FakeLaserGateway();
      final host = FakeWidgetHost();
      final container = containerFor(gateway: gateway, host: host);
      addTearDown(container.dispose);
      await container.read(todayHomeProvider.future);
      await container.read(prayerHorizonProvider.future);
      final notifier = container.read(laserLiveActivityProvider.notifier);
      await notifier.start(now: fixtureNow);

      host.pending = ['pause'];
      gateway.toggleResponse = LaserToggleResponse(
        active: false,
        replayed: false,
        session: LaserSessionDto(
          id: '00000000-0000-4000-8000-0000000000aa',
          mode: 'laser',
          startedAt: '2026-12-12T12:00:00.000Z',
        ),
      );
      await notifier.replayPendingIntents(now: fixtureNow);

      expect(gateway.toggleCalls, hasLength(2));
      expect(host.pending, isEmpty);
      final state = container.read(laserLiveActivityProvider);
      expect(state, isA<LaserLiveActive>());
      expect((state as LaserLiveActive).paused, isTrue);
      final decoded = jsonDecode(host.snapshots.last) as Map<String, dynamic>;
      expect((decoded['laser'] as Map<String, dynamic>)['paused'], isTrue);
    },
  );

  test('replayPendingIntents replays complete as a status update, ends the '
      'activity and re-snapshots completed', () async {
    final gateway = FakeLaserGateway();
    final host = FakeWidgetHost();
    final container = containerFor(gateway: gateway, host: host);
    addTearDown(container.dispose);
    await container.read(todayHomeProvider.future);
    await container.read(prayerHorizonProvider.future);
    final notifier = container.read(laserLiveActivityProvider.notifier);
    await notifier.start(now: fixtureNow);
    final togglesBefore = gateway.toggleCalls.length;

    host.pending = ['complete'];
    await notifier.replayPendingIntents(now: fixtureNow);

    expect(gateway.toggleCalls, hasLength(togglesBefore));
    expect(gateway.updateCalls, hasLength(1));
    expect(gateway.updateCalls.single.request.status, 'completed');
    expect(gateway.updateCalls.single.request.title, 'Ship the Today Home');
    expect(host.endCalls, 1);
    expect(container.read(laserLiveActivityProvider), isA<LaserLiveIdle>());
    final decoded = jsonDecode(host.snapshots.last) as Map<String, dynamic>;
    expect(
      (decoded['highlight'] as Map<String, dynamic>)['status'],
      'completed',
    );
    expect(decoded.containsKey('laser'), isFalse);
  });

  test(
    'pause replay compensates when toggle reports active (stale pause)',
    () async {
      final gateway = FakeLaserGateway();
      final host = FakeWidgetHost();
      final container = containerFor(gateway: gateway, host: host);
      addTearDown(container.dispose);
      await container.read(todayHomeProvider.future);
      await container.read(prayerHorizonProvider.future);
      final notifier = container.read(laserLiveActivityProvider.notifier);

      // Both toggles report active: the first started a session because the
      // backend already ended the old one, the second pauses it again.
      host.pending = ['pause'];
      await notifier.replayPendingIntents(now: fixtureNow);

      expect(gateway.toggleCalls, hasLength(2));
      expect(container.read(laserLiveActivityProvider), isA<LaserLiveIdle>());
      final decoded = jsonDecode(host.snapshots.last) as Map<String, dynamic>;
      expect(decoded.containsKey('laser'), isFalse);
    },
  );

  test(
    'failed replay re-queues the pending intent flag for the next sync',
    () async {
      final gateway = FakeLaserGateway();
      final host = FakeWidgetHost();
      final container = containerFor(gateway: gateway, host: host);
      addTearDown(container.dispose);
      await container.read(todayHomeProvider.future);
      await container.read(prayerHorizonProvider.future);

      host.pending = ['complete'];
      gateway.updateFailure = const GatewayNetwork();
      final notifier = container.read(laserLiveActivityProvider.notifier);
      await notifier.replayPendingIntents(now: fixtureNow);

      final decoded = jsonDecode(host.snapshots.last) as Map<String, dynamic>;
      final pending = decoded['pendingIntents'] as List<dynamic>;
      expect(pending, hasLength(1));
      expect((pending.single as Map<String, dynamic>)['action'], 'complete');
    },
  );

  test(
    'start tolerates a gateway failure without throwing or starting',
    () async {
      final gateway = FakeLaserGateway()
        ..toggleFailure = const GatewayNetwork();
      final host = FakeWidgetHost();
      final container = containerFor(gateway: gateway, host: host);
      addTearDown(container.dispose);
      await container.read(todayHomeProvider.future);
      await container.read(prayerHorizonProvider.future);

      final notifier = container.read(laserLiveActivityProvider.notifier);
      await notifier.start(now: fixtureNow);

      expect(host.starts, isEmpty);
      expect(container.read(laserLiveActivityProvider), isA<LaserLiveIdle>());
    },
  );

  test(
    'native host is a safe no-op when the platform channel is missing',
    () async {
      const host = PigeonNativeWidgetHost();
      await expectLater(
        host.updateHighlightSnapshot('{"schemaVersion":1}'),
        completes,
      );
      await expectLater(
        host.startLaserLiveActivity('Deep work', '2026-12-12T15:30:00.000Z'),
        completes,
      );
      await expectLater(host.endLaserLiveActivity(), completes);
      expect(await host.drainPendingIntents(), isEmpty);
    },
  );
}
