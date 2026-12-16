import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_idempotency.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';

import 'task303b_support.dart';
import 'task304b_support.dart';

void main() {
  late FakeRegimenGateway gateway;
  late MemoryHealthCache cache;
  late CachedRegimenRepository repository;

  setUp(() {
    gateway = FakeRegimenGateway();
    cache = MemoryHealthCache();
    repository = CachedRegimenRepository(gateway: gateway, cache: cache);
  });

  group('loadStack', () {
    test('online snapshot joins logs and caches stack + regimens', () async {
      gateway
        ..stack = sampleDayStack(withTakenFasted: true)
        ..dayLogs = [
          RegimenLogView(
            id: 'log-1',
            regimenId: 'reg-levo',
            status: DoseStatus.taken,
            scheduledFor: DateTime.utc(2026, 12, 16, 7),
            takenAt: DateTime.utc(2026, 12, 16, 7, 5),
          ),
        ];
      final snapshot = await repository.loadStack(date: '2026-12-16');
      expect(snapshot.offline, isFalse);
      expect(snapshot.stack.slots.first.status, DoseStatus.taken);
      expect(snapshot.stack.slots.first.takenAt, isNotNull);
      expect(snapshot.regimens, hasLength(3));
      expect(
        cache.values.keys,
        containsAll(['regimens.stack', 'regimens.list']),
      );
    });

    test('offline falls back to the encrypted cache', () async {
      await repository.loadStack(date: '2026-12-16');
      gateway.failure = const HealthFailure(
        'offline',
        kind: HealthFailureKind.offline,
      );
      final snapshot = await repository.loadStack(date: '2026-12-16');
      expect(snapshot.offline, isTrue);
      expect(snapshot.stack.slots, hasLength(3));
      expect(snapshot.regimens.first.name, 'Levothyroxine');
      expect(snapshot.regimens.first.estimatedPackCostEgp, '265.0000');
    });

    test('throws when offline with no cache (Error face)', () async {
      gateway.failure = const HealthFailure(
        'offline',
        kind: HealthFailureKind.offline,
      );
      await expectLater(
        repository.loadStack(date: '2026-12-16'),
        throwsA(isA<HealthFailure>()),
      );
    });
  });

  group('logDose / takeAllInSlot (plan D4)', () {
    test('uses the deterministic client_event_id for the slot', () async {
      final slot = sampleSlot(
        scheduledFor: DateTime.utc(2026, 12, 16, 7),
      );
      final outcome = await repository.logDose(
        slot,
        takenAt: DateTime.utc(2026, 12, 16, 7),
      );
      final call = gateway.logDoseCalls.single;
      expect(call.regimenId, 'reg-levo');
      expect(call.action, 'taken');
      expect(
        call.clientEventId,
        regimenDoseEventId(
          regimenId: 'reg-levo',
          scheduledForIso: '2026-12-16T07:00:00.000Z',
        ),
      );
      expect(call.scheduledFor, '2026-12-16T07:00:00.000Z');
      expect(call.takenAt, '2026-12-16T07:00:00.000Z');
      // Fixture #36: 8 -> 7 at threshold 7 flags refill_due.
      expect(outcome.pillsRemaining, 7);
      expect(outcome.refillDue, isTrue);
      // Fixture #33: 07:00 + 45m -> safe coffee/meal 07:45.
      expect(
        outcome.safeCoffeeMealAt,
        DateTime.utc(2026, 12, 16, 7, 45).toLocal(),
      );
    });

    test('anchor-less slots keep one stable daily idempotency key', () async {
      const unscheduled = RegimenSlotView(
        regimenId: 'reg-prn',
        name: 'Paracetamol',
        regimenType: 'as_needed_prn',
        group: SlotGroupKey.unscheduled,
        groupWire: 'unscheduled',
        scheduledFor: null,
        status: DoseStatus.pending,
        shiftedByConflict: false,
        foodRule: 'any',
      );
      final firstTap = await repository.logDose(
        unscheduled,
        takenAt: DateTime.utc(2026, 12, 16, 7),
      );
      final secondTap = await repository.logDose(
        unscheduled,
        takenAt: DateTime.utc(2026, 12, 16, 7, 0, 7),
      );
      expect(gateway.logDoseCalls, hasLength(2));
      expect(
        gateway.logDoseCalls[0].clientEventId,
        gateway.logDoseCalls[1].clientEventId,
      );
      final localMidnightUtc = DateTime(2026, 12, 16).toUtc().toIso8601String();
      expect(gateway.logDoseCalls[0].scheduledFor, localMidnightUtc);
      expect(gateway.logDoseCalls[1].scheduledFor, localMidnightUtc);
      // Local 00:30 must stay on the local civil day (not yesterday's UTC day).
      final afterMidnight = await repository.logDose(
        unscheduled,
        takenAt: DateTime(2026, 12, 16, 0, 30),
      );
      expect(afterMidnight.regimenId, 'reg-prn');
      expect(gateway.logDoseCalls[2].scheduledFor, localMidnightUtc);
      final nextDay = await repository.logDose(
        unscheduled,
        takenAt: DateTime(2026, 12, 17, 7),
      );
      expect(
        gateway.logDoseCalls[3].clientEventId,
        isNot(gateway.logDoseCalls[0].clientEventId),
      );
      expect(nextDay.regimenId, 'reg-prn');
      expect(firstTap.regimenId, secondTap.regimenId);
    });

    test('takeAllInSlot fans out once per pending slot only', () async {
      final taken = sampleSlot(
        regimenId: 'reg-taken',
        name: 'Vitamin D',
        status: DoseStatus.taken,
        scheduledFor: DateTime.utc(2026, 12, 16, 7),
      );
      final pendingA = sampleSlot(scheduledFor: DateTime.utc(2026, 12, 16, 7));
      final pendingB = sampleSlot(
        regimenId: 'reg-omega',
        name: 'Omega-3',
        fastedBufferMin: null,
        foodRule: 'with_fatty_meal',
        activeIngredients: const ['omega_3'],
        scheduledFor: DateTime.utc(2026, 12, 16, 7, 30),
      );
      gateway
        ..dayLogs = const []
        ..regimens = [
          ...sampleRegimens(),
          const RegimenView(
            id: 'reg-omega',
            name: 'Omega-3',
            regimenType: 'daily_supplement',
            active: true,
            brandConsistencyRequired: false,
            pillsRemaining: 10,
            refillThresholdDays: 7,
          ),
        ];
      final group = SlotGroupView(
        key: SlotGroupKey.morningFasted,
        slots: [taken, pendingA, pendingB],
      );
      final outcomes = await repository.takeAllInSlot(
        group,
        takenAt: DateTime.utc(2026, 12, 16, 7, 1),
      );
      expect(outcomes, hasLength(2));
      expect(gateway.logDoseCalls, hasLength(2));
      expect(
        gateway.logDoseCalls.map((c) => c.regimenId),
        ['reg-levo', 'reg-omega'],
      );
      // Deterministic and distinct per slot.
      expect(
        gateway.logDoseCalls.map((c) => c.clientEventId).toSet(),
        hasLength(2),
      );
      expect(outcomes.first.safeCoffeeMealAt, isNotNull);
      // Omega-3 is not fasted: no buffer.
      expect(outcomes.last.safeCoffeeMealAt, isNull);
    });
  });

  group('autoSpaceSafely (plan D5)', () {
    test('PATCHes each proposal anchor and returns updated rows', () async {
      final stack = sampleDayStack();
      final updated = await repository.autoSpaceSafely(stack.proposals);
      expect(gateway.anchorPatches, [
        (regimenId: 'reg-multi', proposedAnchor: 'with_main_meal'),
        (regimenId: 'reg-mag', proposedAnchor: 'before_sleep'),
      ]);
      expect(updated, hasLength(2));
    });
  });

  group('restock / create / update', () {
    test('restock adds pills through the gateway', () async {
      final updated = await repository.restock(
        regimenId: 'reg-levo',
        pillsAdded: 30,
      );
      expect(gateway.restockCalls.single.pillsAdded, 30);
      expect(updated.pillsRemaining, 38);
    });

    test('createRegimen forwards the sheet fields', () async {
      final created = await repository.createRegimen(
        name: 'Vitamin D3',
        regimenType: 'daily_supplement',
        activeIngredients: const ['vitamin_d'],
        dosageAmount: '1000',
        dosageUnit: 'IU',
        timingAnchor: 'with_main_meal',
        foodRule: 'with_fatty_meal',
        pillsRemaining: 60,
        packSize: 60,
        refillThresholdDays: 7,
        estimatedPackCostEgp: '180.0000',
      );
      expect(created.id, 'reg-new');
      final body = gateway.createRegimenCalls.single;
      expect(body['name'], 'Vitamin D3');
      expect(body['timing_anchor'], 'with_main_meal');
      expect(body['estimated_pack_cost_egp'], '180.0000');
    });

    test('updateRegimen forwards only the supplied fields', () async {
      await repository.updateRegimen(
        'reg-levo',
        name: 'Levothyroxine (new brand)',
        active: false,
      );
      expect(gateway.updateCalls.single.body, {
        'name': 'Levothyroxine (new brand)',
        'active': false,
      });
    });
  });

  group('labs', () {
    test('loadLabs caches results and falls back offline', () async {
      final online = await repository.loadLabs();
      expect(online.offline, isFalse);
      expect(online.results, hasLength(6));
      gateway.labsFailure = const HealthFailure(
        'offline',
        kind: HealthFailureKind.offline,
      );
      final offline = await repository.loadLabs();
      expect(offline.offline, isTrue);
      expect(offline.results, hasLength(6));
      expect(offline.results.first.value!.formatTrimmed(), '4.1');
    });

    test('throws when labs fail and nothing is cached', () async {
      gateway.labsFailure = const HealthFailure(
        'offline',
        kind: HealthFailureKind.offline,
      );
      await expectLater(
        repository.loadLabs(),
        throwsA(isA<HealthFailure>()),
      );
    });

    test('createLabResult forwards fields', () async {
      final created = await repository.createLabResult(
        biomarkerKey: 'vitamin_d',
        value: '14.0000',
        refLow: '30.0000',
        unit: 'ng/mL',
      );
      expect(created.id, 'lab-new');
      expect(gateway.createLabCalls.single['value'], '14.0000');
    });

    test(
      'loadSummary caches and serves the cached copy when offline',
      () async {
        final online = await repository.loadSummary();
        expect(online.markdown, contains('TSH'));
        gateway.failure = const HealthFailure(
          'offline',
          kind: HealthFailureKind.offline,
        );
        final cached = await repository.loadSummary();
        expect(cached.markdown, online.markdown);
        expect(cached.disclaimer, online.disclaimer);
      },
    );

    test('throws when the summary fails and no cache exists', () async {
      gateway.summaryFails = true;
      await expectLater(
        repository.loadSummary(),
        throwsA(isA<StateError>()),
      );
    });
  });
}
