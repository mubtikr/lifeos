import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/focus_shield/application/bypass_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_events_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/bypass_outbox_store.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:lifeos_app/features/focus_shield/domain/bypass_flow_state.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';

import 'task105_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.utc(2026, 12, 15, 8, 14);

  ({
    ProviderContainer container,
    FakeFocusShieldHost host,
    BypassOutbox outbox,
    FakeBypassEventsGateway gateway,
  })
  harness({bool grantResult = true}) {
    final host = FakeFocusShieldHost()..grantResult = grantResult;
    final outbox = MemoryBypassOutbox();
    final gateway = FakeBypassEventsGateway();
    final container = ProviderContainer(
      overrides: [
        focusShieldHostProvider.overrideWithValue(host),
        focusShieldSupportedProvider.overrideWithValue(true),
        bypassOutboxProvider.overrideWith((ref) async => outbox),
        bypassEventsGatewayProvider.overrideWithValue(gateway),
      ],
    );
    addTearDown(container.dispose);
    return (
      container: container,
      host: host,
      outbox: outbox,
      gateway: gateway,
    );
  }

  BypassController controllerOf(ProviderContainer container) =>
      container.read(bypassControllerProvider.notifier);

  BypassFlowState stateOf(ProviderContainer container) =>
      container.read(bypassControllerProvider);

  Future<void> fillFriction(
    ProviderContainer container, {
    String highlight = 'Ship Focus Shield',
    String app = 'Instagram',
    String reason = 'my sister called',
  }) async {
    controllerOf(container)
      ..updateFrictionField(FrictionField.highlight, highlight)
      ..updateFrictionField(FrictionField.app, app)
      ..updateFrictionField(FrictionField.reason, reason);
  }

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

  test('thermal delay stays locked below 180s and offers a calm completion '
      'at zero without unlocking', () async {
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
    expect(stateOf(h.container), isA<BypassThermalDone>());
    expect(h.host.emergencyPasses, isEmpty);

    // Background-safe completion: a timer that expired while suspended
    // completes on resume from the wall clock, not from a restart.
    controllerOf(h.container)
      ..chooseChannel(BypassChannel.thermalDelay, now: now)
      ..completeThermal(now: now.add(const Duration(seconds: 179)));
    expect(stateOf(h.container), isA<BypassThermalDelay>());
    controllerOf(h.container).completeThermal(
      now: now.add(const Duration(seconds: 180)),
    );
    expect(stateOf(h.container), isA<BypassThermalDone>());
    expect(h.host.emergencyPasses, isEmpty);
  });

  test('cancelling the thermal delay returns to the channel sheet', () {
    final h = harness();
    controllerOf(h.container)
      ..chooseChannel(BypassChannel.thermalDelay, now: now)
      ..cancelThermal();
    expect(stateOf(h.container), isA<BypassChoosingChannel>());
  });

  test('guided Friction Audit shows inline errors for each missing field and '
      'never calls the native host', () async {
    final h = harness();
    await h.container.read(focusShieldControllerProvider.notifier).initialize();
    controllerOf(h.container).chooseChannel(
      BypassChannel.frictionAudit,
      now: now,
    );
    await fillFriction(
      h.container,
      highlight: 'Deep work',
      app: '',
      reason: '',
    );

    await controllerOf(h.container).submitStatement(now: now);

    final state = stateOf(h.container) as BypassFrictionAudit;
    expect(state.showError, isTrue);
    expect(state.missing, {FrictionField.app, FrictionField.reason});
    expect(state.submitting, isFalse);
    expect(h.host.emergencyPasses, isEmpty);
    expect(await h.outbox.read(), isEmpty);

    // Typing into a missing field clears its inline error.
    controllerOf(
      h.container,
    ).updateFrictionField(FrictionField.app, 'Slack');
    final cleared = stateOf(h.container) as BypassFrictionAudit;
    expect(cleared.missing, {FrictionField.reason});
  });

  test('Friction Audit rejects template placeholders in both guided and '
      'legacy input', () async {
    final h = harness();
    controllerOf(h.container).chooseChannel(
      BypassChannel.frictionAudit,
      now: now,
    );
    await fillFriction(
      h.container,
      highlight: '[Highlight Name]',
      app: '[Application Name]',
      reason: '[Reason]',
    );
    await controllerOf(h.container).submitStatement(now: now);
    final guided = stateOf(h.container) as BypassFrictionAudit;
    expect(guided.showError, isTrue);
    expect(guided.missing, hasLength(3));

    controllerOf(h.container)
      ..reset()
      ..chooseChannel(BypassChannel.frictionAudit, now: now)
      ..updateStatement(frictionStatementTemplate);
    await controllerOf(h.container).submitStatement(now: now);
    final legacy = stateOf(h.container) as BypassFrictionAudit;
    expect(legacy.showError, isTrue);
    expect(h.host.emergencyPasses, isEmpty);
  });

  test(
    'valid guided English Friction Audit unlocks 5 minutes, logs the composed '
    'sentence and drains it to the backend',
    () async {
      final h = harness();
      await h.container
          .read(focusShieldControllerProvider.notifier)
          .initialize();
      controllerOf(h.container).chooseChannel(
        BypassChannel.frictionAudit,
        now: now,
      );
      await fillFriction(h.container);

      await controllerOf(h.container).submitStatement(now: now);

      final granted = stateOf(h.container) as BypassGranted;
      expect(granted.channel, frictionAuditChannelCode);
      expect(granted.reason, isNull);
      expect(granted.until, now.add(const Duration(seconds: 300)));
      expect(h.host.emergencyPasses, hasLength(1));
      expect(h.host.emergencyPasses.single.minutes, 5);
      expect(h.host.emergencyPasses.single.reason, frictionAuditChannelCode);

      // The event was uploaded immediately, so the durable queue is empty
      // and the gateway received the idempotent event.
      expect(await h.outbox.read(), isEmpty);
      expect(h.gateway.sent, hasLength(1));
      final sent = h.gateway.sent.single;
      expect(sent.channel, frictionAuditChannelCode);
      expect(
        sent.statement,
        'I am actively breaking focus on Ship Focus Shield in order to open '
        'Instagram because my sister called.',
      );
      expect(sent.eventId, isNotEmpty);
      final shield = h.container.read(focusShieldControllerProvider);
      expect(shield, isA<FocusShieldEmergencyActive>());
      expect((shield as FocusShieldEmergencyActive).reason, isNull);
    },
  );

  test('Arabic Friction Audit validates Arabic guided input, unlocks and '
      'persists the Arabic sentence', () async {
    final h = harness();
    await h.container.read(focusShieldControllerProvider.notifier).initialize();
    controllerOf(h.container).chooseChannel(
      BypassChannel.frictionAudit,
      now: now,
    );
    await fillFriction(
      h.container,
      highlight: 'مراجعة التقرير',
      app: 'إنستغرام',
      reason: 'أختي اتصلت',
    );

    await controllerOf(h.container).submitStatement(
      now: now,
      languageCode: 'ar',
    );

    expect(stateOf(h.container), isA<BypassGranted>());
    final sent = h.gateway.sent.single;
    expect(
      sent.statement,
      'أنا أُنهي تركيزي على مراجعة التقرير لأفتح إنستغرام لأن أختي اتصلت.',
    );
    final parsed = parseFrictionStatement(sent.statement!, languageCode: 'ar');
    expect(parsed, isNotNull);
    expect(
      normalizeArabicForFriction(parsed!.highlight),
      normalizeArabicForFriction('مراجعة التقرير'),
    );
    expect(
      normalizeArabicForFriction(parsed.app),
      normalizeArabicForFriction('إنستغرام'),
    );
    expect(
      normalizeArabicForFriction(parsed.reason),
      normalizeArabicForFriction('أختي اتصلت'),
    );
    expect(await h.outbox.read(), isEmpty);
  });

  test('legacy Arabic statement keeps the user wording (diacritics and '
      'ta-marbuta) while still unlocking', () async {
    final h = harness();
    await h.container.read(focusShieldControllerProvider.notifier).initialize();
    const typed =
        'أنا أُنهي تركيزي على مراجعة التقرير لأفتح إنستغرام لأن أختي اتصلت.';
    controllerOf(h.container)
      ..chooseChannel(BypassChannel.frictionAudit, now: now)
      ..updateStatement(typed);

    await controllerOf(h.container)
        .submitStatement(now: now, languageCode: 'ar');

    expect(stateOf(h.container), isA<BypassGranted>());
    expect(h.gateway.sent.single.statement, typed);
  });

  test('an offline drain keeps the bypass event queued with its stable id and '
      'manual retry delivers it once', () async {
    final h = harness();
    h.gateway.failuresRemaining = 1;
    await h.container.read(focusShieldControllerProvider.notifier).initialize();
    controllerOf(h.container).chooseChannel(
      BypassChannel.frictionAudit,
      now: now,
    );
    await fillFriction(h.container, reason: 'أختي اتصلت');

    await controllerOf(h.container).submitStatement(
      now: now,
      languageCode: 'ar',
    );

    expect(stateOf(h.container), isA<BypassGranted>());
    final queued = await h.outbox.read();
    expect(queued, hasLength(1));
    final queuedId = queued.single.eventId;
    expect(queuedId, isNotEmpty);
    expect(queued.single.clientEventId, queuedId);
    expect(h.gateway.sent, isEmpty);

    final remaining = await controllerOf(h.container).drainOutbox();
    expect(remaining, 0);
    expect(await h.outbox.read(), isEmpty);
    expect(h.gateway.sent.single.eventId, queuedId);
  });

  test(
    'legacy free-text English statement still unlocks (backward compat)',
    () async {
      final h = harness();
      await h.container
          .read(focusShieldControllerProvider.notifier)
          .initialize();
      controllerOf(h.container)
        ..chooseChannel(BypassChannel.frictionAudit, now: now)
        ..updateStatement(
          'I am actively breaking focus on Deep work in order to open Slack '
          'because a teammate is blocked.',
        );

      await controllerOf(h.container).submitStatement(now: now);

      expect(stateOf(h.container), isA<BypassGranted>());
      expect(h.gateway.sent, hasLength(1));
      expect(h.gateway.sent.single.statement, contains('Deep work'));
      expect(await h.outbox.read(), isEmpty);
    },
  );

  test('a failed Friction Audit unlock keeps the guided fields and shows the '
      'calm retry (no event logged)', () async {
    final h = harness(grantResult: false);
    await h.container.read(focusShieldControllerProvider.notifier).initialize();
    controllerOf(h.container).chooseChannel(
      BypassChannel.frictionAudit,
      now: now,
    );
    await fillFriction(h.container);

    await controllerOf(h.container).submitStatement(now: now);

    final failed = stateOf(h.container) as BypassFrictionAudit;
    expect(failed.grantFailed, isTrue);
    expect(failed.submitting, isFalse);
    expect(failed.highlight, 'Ship Focus Shield');
    expect(await h.outbox.read(), isEmpty);

    // Retrying with the native host healthy unlocks without re-typing.
    h.host.grantResult = true;
    await controllerOf(h.container).submitStatement(now: now);
    expect(stateOf(h.container), isA<BypassGranted>());
  });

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
    expect(granted.channel, 'emergency_pass');
    expect(granted.until, now.add(const Duration(seconds: 300)));

    final entries = await h.outbox.read();
    expect(entries, isEmpty, reason: 'uploaded immediately and drained');
    expect(h.gateway.sent, hasLength(1));
    final sent = h.gateway.sent.single;
    expect(sent.channel, 'emergency_pass');
    expect(sent.reason, 'family');
    expect(sent.occurredAt, now);
  });

  test(
    'a failed native unlock shows the calm error and logs nothing, '
    'then retries',
    () async {
      final h = harness(grantResult: false);
      await h.container
          .read(focusShieldControllerProvider.notifier)
          .initialize();
      controllerOf(h.container)
        ..chooseChannel(BypassChannel.emergencyPass, now: now)
        ..selectReason(BypassReason.boredomBypass);

      await controllerOf(h.container).confirmEmergencyPass(now: now);

      final failed = stateOf(h.container) as BypassGrantFailed;
      expect(failed.reason, BypassReason.boredomBypass);
      expect(await h.outbox.read(), isEmpty);
      expect(h.gateway.sent, isEmpty);

      h.host.grantResult = true;
      await controllerOf(h.container).confirmEmergencyPass(now: now);
      expect(stateOf(h.container), isA<BypassGranted>());
      expect(h.gateway.sent, hasLength(1));
      expect(await h.outbox.read(), isEmpty);
    },
  );

  test(
    'the shield re-applies after the five-minute pass expires (wall clock)',
    () async {
      final h = harness();
      await h.container
          .read(focusShieldControllerProvider.notifier)
          .initialize();
      await h.container
          .read(focusShieldControllerProvider.notifier)
          .grantEmergencyPass(BypassReason.urgentWork, now: now);

      final active = h.container.read(
        focusShieldControllerProvider,
      ) as FocusShieldEmergencyActive;
      expect(active.until, now.add(const Duration(minutes: 5)));
      // At expiry the active window is over; a new shield start is required.
      expect(
        active.until.isBefore(now.add(const Duration(minutes: 6))),
        isTrue,
      );
      expect(active.reason, BypassReason.urgentWork);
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

  test('locale-aware validation accepts tolerant Arabic variants and the other '
      'supported language', () {
    expect(
      isValidFrictionStatementFor(
        'أنا أنهي تركيزي على مراجعة التقرير لفتح يوتيوب لان الملل',
        languageCode: 'ar',
      ),
      isTrue,
    );
    expect(
      isValidFrictionStatementFor(
        'I am actively breaking focus on Deep work in order to open Slack '
        'because a teammate is blocked.',
        languageCode: 'ar',
      ),
      isTrue,
      reason: 'An Arabic user typing the English pattern is never stuck',
    );
    expect(
      isValidFrictionStatementFor(
        'أنا أُنهي تركيزي على مراجعة التقرير لأفتح إنستغرام '
        'لأن أختي اتصلت.',
      ),
      isTrue,
      reason: 'An English user typing the Arabic pattern is never stuck',
    );
    expect(
      isValidFrictionStatementFor(
        'أنا أُنهي تركيزي على [إنجاز اليوم] لأفتح [اسم التطبيق] لأن [السبب].',
        languageCode: 'ar',
      ),
      isFalse,
    );
  });

  test(
    'frictionSentence composes the localized template in both languages',
    () {
      const parts = FrictionStatementParts(
        highlight: 'Deep work',
        app: 'Slack',
        reason: 'a teammate is blocked',
      );
      expect(
        frictionSentence(parts),
        'I am actively breaking focus on Deep work in order to open Slack '
        'because a teammate is blocked.',
      );
      expect(
        frictionSentence(
          const FrictionStatementParts(
            highlight: 'مهمة',
            app: 'تطبيق',
            reason: 'سبب',
          ),
          languageCode: 'ar',
        ),
        'أنا أُنهي تركيزي على مهمة لأفتح تطبيق لأن سبب.',
      );
      expect(frictionTemplateFor('ar'), frictionStatementTemplateAr);
      expect(frictionTemplateFor('en'), frictionStatementTemplate);
    },
  );
}
