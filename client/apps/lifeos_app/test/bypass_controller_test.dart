import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/bypass_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';

import 'task105_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.utc(2026, 12, 15, 8, 14);

  ({
    ProviderContainer container,
    FakeFocusShieldHost host,
    BypassOutbox outbox,
  })
  harness({bool grantResult = true}) {
    final host = FakeFocusShieldHost()..grantResult = grantResult;
    final outbox = MemoryBypassOutbox();
    final container = ProviderContainer(
      overrides: [
        focusShieldHostProvider.overrideWithValue(host),
        focusShieldSupportedProvider.overrideWithValue(true),
        bypassOutboxProvider.overrideWith((ref) async => outbox),
      ],
    );
    addTearDown(container.dispose);
    return (container: container, host: host, outbox: outbox);
  }

  BypassController controllerOf(ProviderContainer container) =>
      container.read(bypassControllerProvider.notifier);

  BypassFlowState stateOf(ProviderContainer container) =>
      container.read(bypassControllerProvider);

  test('choosing the thermal delay starts the 180-second countdown', () {
    final h = harness();
    controllerOf(h.container).chooseChannel(
      BypassChannel.thermalDelay,
      now: now,
    );

    final state = stateOf(h.container) as BypassThermalDelay;
    expect(state.endsAt, now.add(const Duration(seconds: 180)));
    expect(state.remainingSeconds, 180);
  });

  test('thermal delay stays locked below 180s and returns to the sheet at '
      'zero without unlocking', () async {
    final h = harness();
    await h.container.read(focusShieldControllerProvider.notifier).initialize();
    controllerOf(h.container).chooseChannel(
      BypassChannel.thermalDelay,
      now: now,
    );

    controllerOf(h.container).tickThermal(
      now.add(const Duration(seconds: 10)),
    );
    final state = stateOf(h.container) as BypassThermalDelay;
    expect(state.remainingSeconds, 170);
    expect(state.endsAt, now.add(const Duration(seconds: 180)));

    controllerOf(h.container).tickThermal(
      now.add(const Duration(seconds: 181)),
    );
    expect(stateOf(h.container), isA<BypassChoosingChannel>());
    expect(h.host.emergencyPasses, isEmpty);

    controllerOf(h.container)
      ..chooseChannel(BypassChannel.thermalDelay, now: now)
      ..completeThermal();
    expect(stateOf(h.container), isA<BypassChoosingChannel>());
  });

  test(
    'friction audit requires the full sentence and rejects the template',
    () {
      final h = harness();
      controllerOf(h.container).chooseChannel(
        BypassChannel.frictionAudit,
        now: now,
      );

      controllerOf(h.container).submitStatement();
      final state = stateOf(h.container) as BypassFrictionAudit;
      expect(state.showError, isTrue);

      controllerOf(h.container)
        ..updateStatement(frictionStatementTemplate)
        ..submitStatement();
      final afterTemplate = stateOf(h.container) as BypassFrictionAudit;
      expect(afterTemplate.showError, isTrue);

      controllerOf(h.container)
        ..updateStatement(
          'I am actively breaking focus on Ship Focus Shield in order to open '
          'Instagram because my sister called.',
        )
        ..submitStatement();
      expect(stateOf(h.container), isA<BypassChoosingChannel>());
    },
  );

  test('emergency pass requires a reason before calling the native host', () {
    final h = harness();
    controllerOf(h.container).chooseChannel(
      BypassChannel.emergencyPass,
      now: now,
    );

    controllerOf(h.container).confirmEmergencyPass(now: now);

    final state = stateOf(h.container) as BypassReasonSelection;
    expect(state.showError, isTrue);
    expect(h.host.emergencyPasses, isEmpty);
  });

  test('AC2 — selecting a reason clears 300s, auto-reapplies and logs the '
      'bypass event', () async {
    final h = harness();
    await h.container.read(focusShieldControllerProvider.notifier).initialize();
    controllerOf(h.container).chooseChannel(
      BypassChannel.emergencyPass,
      now: now,
    );
    controllerOf(h.container).selectReason(BypassReason.family);
    expect(
      (stateOf(h.container) as BypassReasonSelection).selectedReason,
      BypassReason.family,
    );

    await controllerOf(h.container).confirmEmergencyPass(now: now);

    expect(h.host.emergencyPasses, hasLength(1));
    expect(h.host.emergencyPasses.single.minutes, 5);
    expect(h.host.emergencyPasses.single.reason, 'family');

    final granted = stateOf(h.container) as BypassGranted;
    expect(granted.reason, BypassReason.family);
    expect(granted.until, now.add(const Duration(seconds: 300)));

    final entries = await h.outbox.read();
    expect(entries, hasLength(1));
    expect(entries.single.channel, 'emergency_pass');
    expect(entries.single.reason, 'family');
    expect(entries.single.occurredAt, now);
  });

  test(
    'a failed native unlock shows the calm error and logs nothing',
    () async {
      final h = harness(grantResult: false);
      await h.container
          .read(focusShieldControllerProvider.notifier)
          .initialize();
      controllerOf(h.container)
        ..chooseChannel(BypassChannel.emergencyPass, now: now)
        ..selectReason(BypassReason.boredomBypass);

      await controllerOf(h.container).confirmEmergencyPass(now: now);

      expect(stateOf(h.container), isA<BypassGrantFailed>());
      expect(await h.outbox.read(), isEmpty);
    },
  );

  test('reason categories match the Doc 02 §2.3 wire codes', () {
    expect(BypassReason.values.map((reason) => reason.wireCode), [
      'family',
      'urgent_work',
      'financial',
      'boredom_bypass',
    ]);
  });

  test('isValidFrictionStatement accepts a filled sentence and rejects partial '
      'ones', () {
    expect(isValidFrictionStatement(''), isFalse);
    expect(
      isValidFrictionStatement(
        'I am actively breaking focus on [Highlight Name] in order to open '
        '[Application Name] because [Reason].',
      ),
      isFalse,
    );
    expect(
      isValidFrictionStatement(
        'I am actively breaking focus on Deep work in order to open Slack '
        'because a teammate is blocked.',
      ),
      isTrue,
    );
  });
}
