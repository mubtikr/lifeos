/// T-P4-02 / T-W6-01 coverage for the Horizon OAuth return handling, the
/// Level 2 Auto-Block Rules controller and its panel faces.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/horizon/application/horizon_auto_rules_controller.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/data/horizon_gateway.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_oauth_return_link.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/horizon_auto_block_panel.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:material_ui/material_ui.dart';

import 'horizon_support.dart';
import 'task103b_support.dart';

ProviderContainer _container({
  required ScopedCacheStore store,
  required FakeHorizonGateway gateway,
  FakeExternalUrlLauncher? launcher,
}) {
  return ProviderContainer(
    overrides: horizonOverrides(
      store: store,
      gateway: gateway,
      launcher: launcher,
    ).cast(),
  );
}

Widget _panelApp({
  required ScopedCacheStore store,
  required FakeHorizonGateway gateway,
}) {
  return horizonTestApp(
    overrides: horizonOverrides(store: store, gateway: gateway),
    home: const Scaffold(body: HorizonAutoBlockPanel()),
  );
}

void main() {
  group('HorizonOAuthReturnLink.tryParse', () {
    test('maps connected aliases and ignores scheme/host casing', () {
      for (final status in const ['connected', 'success', 'ok', 'CONNECTED']) {
        final link = HorizonOAuthReturnLink.tryParse(
          Uri.parse('lifeos://oauth/google-calendar?status=$status'),
        );
        expect(
          link?.status,
          HorizonOAuthReturnStatus.connected,
          reason: status,
        );
        expect(link?.errorCode, isNull);
      }
      expect(
        HorizonOAuthReturnLink.tryParse(
          Uri.parse('LIFEOS://OAuth/Google-Calendar?status=connected'),
        )?.status,
        HorizonOAuthReturnStatus.connected,
      );
      expect(
        HorizonOAuthReturnLink.tryParse(
          Uri.parse('lifeos://google-calendar?status=ok'),
        )?.status,
        HorizonOAuthReturnStatus.connected,
      );
    });

    test('maps denied and structured error codes', () {
      final denied = HorizonOAuthReturnLink.tryParse(
        Uri.parse('lifeos://oauth/google-calendar?error=access_denied'),
      );
      expect(denied?.status, HorizonOAuthReturnStatus.denied);
      expect(denied?.errorCode, 'access_denied');

      final statusDenied = HorizonOAuthReturnLink.tryParse(
        Uri.parse('lifeos://oauth/google-calendar?status=denied'),
      );
      expect(statusDenied?.status, HorizonOAuthReturnStatus.denied);
      expect(statusDenied?.errorCode, 'access_denied');

      final expired = HorizonOAuthReturnLink.tryParse(
        Uri.parse('lifeos://oauth/google-calendar?error=state_expired'),
      );
      expect(expired?.status, HorizonOAuthReturnStatus.error);
      expect(expired?.errorCode, 'state_expired');

      final server = HorizonOAuthReturnLink.tryParse(
        Uri.parse('lifeos://oauth/google-calendar?error=server_error'),
      );
      expect(server?.status, HorizonOAuthReturnStatus.error);
      expect(server?.errorCode, 'oauth_exchange_failed');

      final unknown = HorizonOAuthReturnLink.tryParse(
        Uri.parse('lifeos://oauth/google-calendar?error=teapot'),
      );
      expect(unknown?.status, HorizonOAuthReturnStatus.error);
      expect(unknown?.errorCode, 'unknown');

      final bareError = HorizonOAuthReturnLink.tryParse(
        Uri.parse('lifeos://oauth/google-calendar?status=error'),
      );
      expect(bareError?.status, HorizonOAuthReturnStatus.error);
      expect(bareError?.errorCode, 'unknown');
    });

    test('ignores unrelated links and links without an outcome', () {
      for (final raw in const [
        'https://oauth/google-calendar?status=connected',
        'lifeos://oauth/clickup?status=connected',
        'lifeos://today',
        'lifeos://oauth/google-calendar',
        'lifeos://oauth/google-calendar?foo=bar',
      ]) {
        expect(
          HorizonOAuthReturnLink.tryParse(Uri.parse(raw)),
          isNull,
          reason: raw,
        );
      }
    });
  });

  group('HorizonAutoRulesController', () {
    test('loads rules keyed by rule_type with disabled defaults', () async {
      final gateway = FakeHorizonGateway()
        ..rules = const [
          HorizonAutoRule(
            ruleType: 'highlight_lock',
            enabled: true,
            bufferMinutes: 15,
          ),
          HorizonAutoRule(ruleType: 'wind_down', enabled: true),
        ];
      final container = _container(
        store: await memoryScopedStore(),
        gateway: gateway,
      );
      addTearDown(container.dispose);

      final snapshot = await container.read(horizonAutoRulesProvider.future);
      expect(snapshot.unavailable, isFalse);
      expect(gateway.fetchRulesCalls, 1);
      final highlight = snapshot.ruleFor(HorizonProtectiveRule.highlightLock);
      expect(highlight.enabled, isTrue);
      expect(highlight.bufferMinutes, 15);
      expect(
        snapshot.ruleFor(HorizonProtectiveRule.windDown).enabled,
        isTrue,
      );
      // Never-stored rule falls back to disabled with no buffer.
      final prayer = snapshot.ruleFor(HorizonProtectiveRule.prayerBuffer);
      expect(prayer.ruleType, 'prayer_buffer');
      expect(prayer.enabled, isFalse);
      expect(prayer.bufferMinutes, 0);
      expect(snapshot.isSaving(HorizonProtectiveRule.prayerBuffer), isFalse);

      // copyWith replaces only the named fields.
      final copied = snapshot.copyWith(unavailable: true);
      expect(copied.unavailable, isTrue);
      expect(copied.rules, same(snapshot.rules));
      expect(copied.saving, same(snapshot.saving));
    });

    test(
      'unsupported route (404/405/501) yields the unavailable face',
      () async {
        for (final status in const [404, 405, 501]) {
          final container = _container(
            store: await memoryScopedStore(),
            gateway: FakeHorizonGateway()..rulesErrorStatus = status,
          );
          addTearDown(container.dispose);
          final snapshot = await container.read(
            horizonAutoRulesProvider.future,
          );
          expect(snapshot.unavailable, isTrue, reason: '$status');
          expect(snapshot.rules, isEmpty);
        }
      },
    );

    test('other server/network failures stay real errors', () async {
      final server = _container(
        store: await memoryScopedStore(),
        gateway: FakeHorizonGateway()..rulesErrorStatus = 500,
      );
      addTearDown(server.dispose);
      await expectLater(
        server.read(horizonAutoRulesProvider.future),
        throwsA(isA<HorizonServerFailure>()),
      );

      final network = _container(
        store: await memoryScopedStore(),
        gateway: FakeHorizonGateway()..rulesNetworkFail = true,
      );
      addTearDown(network.dispose);
      await expectLater(
        network.read(horizonAutoRulesProvider.future),
        throwsA(isA<HorizonNetworkFailure>()),
      );
    });

    test('setRule saves optimistically and reverts on failure', () async {
      final gateway = FakeHorizonGateway();
      final container = _container(
        store: await memoryScopedStore(),
        gateway: gateway,
      );
      addTearDown(container.dispose);
      final notifier = container.read(horizonAutoRulesProvider.notifier);
      await container.read(horizonAutoRulesProvider.future);

      final ok = await notifier.setRule(
        HorizonProtectiveRule.highlightLock,
        enabled: true,
      );
      expect(ok, isTrue);
      expect(gateway.putPayloads, hasLength(1));
      expect(gateway.putPayloads.single.ruleType, 'highlight_lock');
      expect(gateway.putPayloads.single.enabled, isTrue);
      expect(gateway.putPayloads.single.bufferMinutes, 0);
      var snapshot = container.read(horizonAutoRulesProvider).requireValue;
      expect(
        snapshot.ruleFor(HorizonProtectiveRule.highlightLock).enabled,
        isTrue,
      );
      expect(snapshot.saving, isEmpty);

      // A no-op change never hits the network.
      expect(
        await notifier.setRule(HorizonProtectiveRule.highlightLock),
        isTrue,
      );
      expect(gateway.putPayloads, hasLength(1));

      // A server failure reverts the optimistic buffer.
      gateway.putFails = true;
      final reverted = await notifier.setRule(
        HorizonProtectiveRule.highlightLock,
        bufferMinutes: 10,
      );
      expect(reverted, isFalse);
      expect(gateway.putPayloads, hasLength(2));
      expect(gateway.putPayloads.last.bufferMinutes, 10);
      snapshot = container.read(horizonAutoRulesProvider).requireValue;
      expect(
        snapshot.ruleFor(HorizonProtectiveRule.highlightLock).bufferMinutes,
        0,
      );
      expect(snapshot.saving, isEmpty);
    });

    test('server echo replaces the optimistic rule', () async {
      final gateway = FakeHorizonGateway()
        ..putEcho = const HorizonAutoRule(
          ruleType: 'prayer_buffer',
          enabled: true,
          bufferMinutes: 10,
        );
      final container = _container(
        store: await memoryScopedStore(),
        gateway: gateway,
      );
      addTearDown(container.dispose);
      final notifier = container.read(horizonAutoRulesProvider.notifier);
      await container.read(horizonAutoRulesProvider.future);

      expect(
        await notifier.setRule(
          HorizonProtectiveRule.prayerBuffer,
          enabled: true,
          bufferMinutes: 5,
        ),
        isTrue,
      );
      expect(gateway.putPayloads.single.bufferMinutes, 5);
      final snapshot = container.read(horizonAutoRulesProvider).requireValue;
      expect(
        snapshot.ruleFor(HorizonProtectiveRule.prayerBuffer).bufferMinutes,
        10,
      );
    });

    test('setRule on the unavailable face never calls the network', () async {
      final gateway = FakeHorizonGateway()..rulesErrorStatus = 404;
      final container = _container(
        store: await memoryScopedStore(),
        gateway: gateway,
      );
      addTearDown(container.dispose);
      final notifier = container.read(horizonAutoRulesProvider.notifier);
      await container.read(horizonAutoRulesProvider.future);

      expect(
        await notifier.setRule(HorizonProtectiveRule.windDown, enabled: true),
        isFalse,
      );
      expect(gateway.putRulesCalls, 0);
      expect(gateway.putPayloads, isEmpty);
    });

    test('refresh re-reads the rules from the gateway', () async {
      final gateway = FakeHorizonGateway();
      final container = _container(
        store: await memoryScopedStore(),
        gateway: gateway,
      );
      addTearDown(container.dispose);
      final notifier = container.read(horizonAutoRulesProvider.notifier);
      expect(
        (await container.read(horizonAutoRulesProvider.future)).rules,
        isEmpty,
      );

      gateway.rules = const [
        HorizonAutoRule(
          ruleType: 'wind_down',
          enabled: true,
          bufferMinutes: 20,
        ),
      ];
      await notifier.refresh();
      final snapshot = container.read(horizonAutoRulesProvider).requireValue;
      expect(gateway.fetchRulesCalls, 2);
      final windDown = snapshot.ruleFor(HorizonProtectiveRule.windDown);
      expect(windDown.enabled, isTrue);
      expect(windDown.bufferMinutes, 20);
    });
  });

  group('Horizon OAuth connect flow', () {
    test('startGoogleConnect launches the consent URL externally', () async {
      final launcher = FakeExternalUrlLauncher();
      final container = _container(
        store: await memoryScopedStore(),
        gateway: FakeHorizonGateway(),
        launcher: launcher,
      );
      addTearDown(container.dispose);
      await container.read(horizonControllerProvider.future);

      final result = await container
          .read(horizonControllerProvider.notifier)
          .startGoogleConnect();
      expect(result, isA<HorizonConnectLaunched>());
      expect(launcher.launched, hasLength(1));
      expect(launcher.launched.single.scheme, 'https');
      expect(launcher.launched.single.host, 'accounts.google.test');
    });

    test('startGoogleConnect maps launch and session failures', () async {
      final launcher = FakeExternalUrlLauncher()..launchResult = false;
      final container = _container(
        store: await memoryScopedStore(),
        gateway: FakeHorizonGateway(),
        launcher: launcher,
      );
      addTearDown(container.dispose);
      await container.read(horizonControllerProvider.future);
      final failed = await container
          .read(horizonControllerProvider.notifier)
          .startGoogleConnect();
      expect((failed as HorizonConnectFailed).code, 'launch_failed');

      // A structured server failure surfaces its code and never launches.
      final serverLauncher = FakeExternalUrlLauncher();
      final serverContainer = _container(
        store: await memoryScopedStore(),
        gateway: FakeHorizonGateway()
          ..sessionError = const HorizonServerFailure(503, 'config_missing'),
        launcher: serverLauncher,
      );
      addTearDown(serverContainer.dispose);
      await serverContainer.read(horizonControllerProvider.future);
      final serverResult = await serverContainer
          .read(horizonControllerProvider.notifier)
          .startGoogleConnect();
      expect((serverResult as HorizonConnectFailed).code, 'config_missing');
      expect(serverLauncher.launched, isEmpty);
    });

    test(
      'handleOAuthReturn refreshes status only for connected links',
      () async {
        final gateway = FakeHorizonGateway()
          ..status = const HorizonGoogleStatus(
            connected: true,
            email: 'founder@lifeos.test',
          );
        final container = _container(
          store: await memoryScopedStore(),
          gateway: gateway,
        );
        addTearDown(container.dispose);
        await container.read(horizonControllerProvider.future);
        final controller = container.read(horizonControllerProvider.notifier);
        final statusCallsAfterLoad = gateway.statusCalls;
        final windowCallsAfterLoad = gateway.windowCalls;

        final ignored = await controller.handleOAuthReturn(
          Uri.parse('lifeos://oauth/clickup?status=connected'),
        );
        expect(ignored, isNull);
        expect(gateway.statusCalls, statusCallsAfterLoad);

        final denied = await controller.handleOAuthReturn(
          Uri.parse('lifeos://oauth/google-calendar?error=access_denied'),
        );
        expect(denied?.status, HorizonOAuthReturnStatus.denied);
        expect(gateway.statusCalls, statusCallsAfterLoad);

        final connected = await controller.handleOAuthReturn(
          Uri.parse('lifeos://oauth/google-calendar?status=connected'),
        );
        expect(connected?.status, HorizonOAuthReturnStatus.connected);
        expect(gateway.statusCalls, greaterThan(statusCallsAfterLoad));
        // A connected return triggers a full refresh of the day window.
        expect(gateway.windowCalls, greaterThan(windowCallsAfterLoad));
      },
    );
  });

  group('HorizonAutoBlockPanel', () {
    testWidgets('renders the three rules and persists toggle + buffer', (
      tester,
    ) async {
      useHorizonSurface(tester);
      final gateway = FakeHorizonGateway();
      await tester.pumpWidget(
        _panelApp(store: await memoryScopedStore(), gateway: gateway),
      );
      await tester.pumpAndSettle();

      expect(find.text('Auto-Block Rules'), findsOneWidget);
      expect(find.text('Today’s Highlight'), findsOneWidget);
      expect(find.text('Prayer time buffers'), findsOneWidget);
      expect(find.text('Wind-down protection'), findsOneWidget);
      expect(find.byType(Switch), findsNWidgets(3));

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(gateway.putPayloads, hasLength(1));
      expect(gateway.putPayloads.single.ruleType, 'highlight_lock');
      expect(gateway.putPayloads.single.enabled, isTrue);
      expect(find.text('0 min buffer'), findsOneWidget);

      await tester.tap(find.byTooltip('Add 5 minutes to buffer'));
      await tester.pumpAndSettle();
      expect(gateway.putPayloads, hasLength(2));
      expect(gateway.putPayloads.last.bufferMinutes, 5);
      expect(find.text('5 min buffer'), findsOneWidget);
    });

    testWidgets('reverts a failed save and shows calm copy', (tester) async {
      useHorizonSurface(tester);
      final gateway = FakeHorizonGateway()..putFails = true;
      await tester.pumpWidget(
        _panelApp(store: await memoryScopedStore(), gateway: gateway),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Couldn’t save this rule. Try again.'), findsOneWidget);
      final switches = tester.widgetList<Switch>(find.byType(Switch));
      expect(switches.first.value, isFalse);

      // Let the SnackBar dismiss timer drain before the test ends.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('shows the honest unavailable face on an older backend', (
      tester,
    ) async {
      useHorizonSurface(tester);
      final gateway = FakeHorizonGateway()..rulesErrorStatus = 404;
      await tester.pumpWidget(
        _panelApp(store: await memoryScopedStore(), gateway: gateway),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Switch), findsNothing);
      expect(
        find.textContaining('Auto-Block Rules aren’t available'),
        findsOneWidget,
      );
    });

    testWidgets('shows the calm load-error face and retries', (tester) async {
      useHorizonSurface(tester);
      final gateway = FakeHorizonGateway()..rulesErrorStatus = 500;
      await tester.pumpWidget(
        _panelApp(store: await memoryScopedStore(), gateway: gateway),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Couldn’t load Auto-Block Rules. Try again.'),
        findsOneWidget,
      );

      gateway.rulesErrorStatus = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(Switch), findsNWidgets(3));
    });
  });
}
