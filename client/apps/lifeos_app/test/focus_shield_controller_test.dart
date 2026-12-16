import 'dart:ui' show AppLifecycleState;

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_bootstrap.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/laser_live_activity_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/native_widget_host.dart';
import 'package:lifeos_app/features/today/data/time_focus_gateway_provider.dart';

import 'task103b_support.dart';
import 'task104_support.dart';
import 'task105_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer containerFor({
    required FakeFocusShieldHost host,
    bool supported = true,
    bool pendingApproval = false,
  }) => ProviderContainer(
    overrides: [
      focusShieldHostProvider.overrideWithValue(host),
      focusShieldSupportedProvider.overrideWithValue(supported),
      focusShieldPendingApprovalProvider.overrideWithValue(pendingApproval),
    ],
  );

  test(
    'initialize lands on Idle without prompting for authorization',
    () async {
      final host = FakeFocusShieldHost();
      final container = containerFor(host: host);
      addTearDown(container.dispose);

      await container.read(focusShieldControllerProvider.notifier).initialize();

      expect(host.authorizationCalls, 0);
      expect(
        container.read(focusShieldControllerProvider),
        isA<FocusShieldIdle>(),
      );
    },
  );

  test(
    'denied authorization on first shield request lands on NotAuthorized '
    'without applying a shield',
    () async {
      final host = FakeFocusShieldHost()..authorized = false;
      final container = containerFor(host: host);
      addTearDown(container.dispose);
      final controller = container.read(focusShieldControllerProvider.notifier);
      await controller.initialize();

      final applied = await controller.startShield();

      expect(applied, isFalse);
      expect(host.authorizationCalls, 1);
      expect(host.appliedShields, isEmpty);
      expect(
        container.read(focusShieldControllerProvider),
        isA<FocusShieldNotAuthorized>(),
      );
    },
  );

  test(
    'off-iOS initialize degrades to Unavailable without native calls',
    () async {
      final host = FakeFocusShieldHost();
      final container = containerFor(host: host, supported: false);
      addTearDown(container.dispose);

      await container.read(focusShieldControllerProvider.notifier).initialize();

      expect(host.authorizationCalls, 0);
      expect(
        container.read(focusShieldControllerProvider),
        isA<FocusShieldUnavailable>(),
      );
    },
  );

  test(
    'iOS Release build awaiting Apple approval lands on Disabled with no '
    'native calls',
    () async {
      final host = FakeFocusShieldHost();
      final container = containerFor(
        host: host,
        supported: false,
        pendingApproval: true,
      );
      addTearDown(container.dispose);
      final controller = container.read(focusShieldControllerProvider.notifier);

      await controller.initialize();
      expect(
        container.read(focusShieldControllerProvider),
        isA<FocusShieldDisabled>(),
      );

      expect(await controller.startShield(), isFalse);
      expect(await controller.pickShieldedApps(), isFalse);
      expect(await controller.stopShield(), isTrue);
      expect(
        await controller.grantEmergencyPass(
          BypassReason.family,
          now: fixtureNow,
        ),
        isFalse,
      );
      expect(host.authorizationCalls, 0);
      expect(host.appliedShields, isEmpty);
      expect(host.pickerCalls, 0);
      expect(host.clearCalls, 0);
      expect(host.emergencyPasses, isEmpty);
      expect(
        container.read(focusShieldControllerProvider),
        isA<FocusShieldDisabled>(),
      );
    },
  );

  test(
    'startShield invokes applyShield with the mode and enters Shielding',
    () async {
      final host = FakeFocusShieldHost();
      final container = containerFor(host: host);
      addTearDown(container.dispose);
      await container.read(focusShieldControllerProvider.notifier).initialize();

      final applied = await container
          .read(focusShieldControllerProvider.notifier)
          .startShield(
            bundleIds: const ['com.instagram.ios'],
            domains: const ['instagram.com'],
            mode: 'deep_lock',
          );

      expect(applied, isTrue);
      expect(host.appliedShields, hasLength(1));
      expect(host.appliedShields.single.mode, 'deep_lock');
      expect(host.appliedShields.single.bundleIds, ['com.instagram.ios']);
      final state = container.read(focusShieldControllerProvider);
      expect(state, isA<FocusShieldShielding>());
      expect((state as FocusShieldShielding).mode, 'deep_lock');
    },
  );

  test('startShield stays Idle when the native host degrades', () async {
    final host = FakeFocusShieldHost()..applyResult = false;
    final container = containerFor(host: host);
    addTearDown(container.dispose);
    await container.read(focusShieldControllerProvider.notifier).initialize();

    await container.read(focusShieldControllerProvider.notifier).startShield();

    expect(
      container.read(focusShieldControllerProvider),
      isA<FocusShieldIdle>(),
    );
  });

  test('stopShield clears the native shield and returns to Idle', () async {
    final host = FakeFocusShieldHost();
    final container = containerFor(host: host);
    addTearDown(container.dispose);
    final controller = container.read(focusShieldControllerProvider.notifier);
    await controller.initialize();
    await controller.startShield();

    await controller.stopShield();

    expect(host.clearCalls, 1);
    expect(
      container.read(focusShieldControllerProvider),
      isA<FocusShieldIdle>(),
    );
  });

  test('grantEmergencyPass requests 5 minutes with the reason wire code and '
      'sets a 300s expiry', () async {
    final host = FakeFocusShieldHost();
    final container = containerFor(host: host);
    addTearDown(container.dispose);
    await container.read(focusShieldControllerProvider.notifier).initialize();

    final granted = await container
        .read(focusShieldControllerProvider.notifier)
        .grantEmergencyPass(BypassReason.urgentWork, now: fixtureNow);

    expect(granted, isTrue);
    expect(host.emergencyPasses.single.minutes, 5);
    expect(host.emergencyPasses.single.reason, 'urgent_work');
    final state = container.read(
      focusShieldControllerProvider,
    ) as FocusShieldEmergencyActive;
    expect(state.until, fixtureNow.add(const Duration(seconds: 300)));
    expect(state.reason, BypassReason.urgentWork);
  });

  test('grantEmergencyPass returns false and keeps state when the host '
      'refuses', () async {
    final host = FakeFocusShieldHost()..grantResult = false;
    final container = containerFor(host: host);
    addTearDown(container.dispose);
    await container.read(focusShieldControllerProvider.notifier).initialize();

    final granted = await container
        .read(focusShieldControllerProvider.notifier)
        .grantEmergencyPass(BypassReason.family, now: fixtureNow);

    expect(granted, isFalse);
    expect(
      container.read(focusShieldControllerProvider),
      isA<FocusShieldIdle>(),
    );
  });

  test(
    'pickShieldedApps presents the native picker only on a supported host',
    () async {
      final host = FakeFocusShieldHost();
      final container = containerFor(host: host);
      addTearDown(container.dispose);

      final picked = await container
          .read(focusShieldControllerProvider.notifier)
          .pickShieldedApps();

      expect(picked, isTrue);
      expect(host.authorizationCalls, 1);
      expect(host.pickerCalls, 1);
    },
  );

  test(
    'AC1 — Laser Mode start applies the shield and pausing clears it',
    () async {
      final gateway = FakeLaserGateway();
      final host = FakeFocusShieldHost();
      final container = ProviderContainer(
        overrides: [
          focusShieldHostProvider.overrideWithValue(host),
          focusShieldSupportedProvider.overrideWithValue(true),
          timeFocusGatewayProvider.overrideWithValue(gateway),
          nativeWidgetHostProvider.overrideWithValue(FakeWidgetHost()),
          todayHomeProvider.overrideWith(
            () =>
                FakeTodayHome(TodayHomePopulated(highlight: gateway.highlight)),
          ),
          prayerHorizonProvider.overrideWith(FixedHorizon.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(todayHomeProvider.future);
      await container.read(prayerHorizonProvider.future);

      container.read(focusShieldBootstrapProvider);
      await pumpEventQueue();
      expect(host.authorizationCalls, 0);

      await container
          .read(laserLiveActivityProvider.notifier)
          .start(
            now: fixtureNow,
          );
      await pumpEventQueue();

      expect(host.authorizationCalls, 1);
      expect(host.appliedShields, hasLength(1));
      expect(host.appliedShields.single.mode, 'standard');
      expect(
        container.read(focusShieldControllerProvider),
        isA<FocusShieldShielding>(),
      );

      gateway.toggleResponse = LaserToggleResponse(
        active: false,
        replayed: false,
        session: LaserSessionDto(
          id: '00000000-0000-4000-8000-0000000000aa',
          mode: 'laser',
          startedAt: '2026-12-12T14:00:00.000Z',
        ),
      );
      await container
          .read(laserLiveActivityProvider.notifier)
          .start(
            now: fixtureNow,
          );
      await pumpEventQueue();

      expect(host.clearCalls, 1);
      expect(
        container.read(focusShieldControllerProvider),
        isA<FocusShieldIdle>(),
      );
    },
  );

  test(
    'bootstrap drains pending bypass requests again on app resume',
    () async {
      final host = FakeFocusShieldHost();
      final container = ProviderContainer(
        overrides: [
          focusShieldHostProvider.overrideWithValue(host),
          focusShieldSupportedProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      container.read(focusShieldBootstrapProvider);
      await pumpEventQueue();
      expect(host.drainCalls, 1);

      TestWidgetsFlutterBinding.instance
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpEventQueue();
      expect(host.drainCalls, 2);
    },
  );

  test(
    'bootstrap opens the bypass flow only when a request was drained',
    () async {
      final host = FakeFocusShieldHost();
      expect(await drainOpensBypassFlow(host), isFalse);

      host.pendingBypassRequests = [
        '{"requestedAtIso":"2026-12-15T08:14:00.000Z"}',
      ];
      expect(await drainOpensBypassFlow(host), isTrue);
      expect(host.pendingBypassRequests, isEmpty);
      expect(await drainOpensBypassFlow(host), isFalse);
    },
  );
}
