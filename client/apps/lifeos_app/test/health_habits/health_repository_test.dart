import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';

import 'task303b_support.dart';

void main() {
  late FakeHealthGateway gateway;
  late MemoryHealthCache cache;
  late FakeBiometricHealthHost host;
  late CachedHealthHabitsRepository repository;

  setUp(() {
    gateway = FakeHealthGateway()
      ..habits = [
        sampleHabit(),
        sampleHabit(id: 'habit-2', title: 'Push-ups', momentum: '88.00'),
      ]
      ..conditions = [sampleCondition()]
      ..rules = [sampleContraindication()];
    cache = MemoryHealthCache();
    host = FakeBiometricHealthHost();
    repository = buildHealthRepository(
      gateway: gateway,
      cache: cache,
      host: host,
    );
  });

  group('loadSnapshot', () {
    test('online snapshot is not offline and is cached', () async {
      final snapshot = await repository.loadSnapshot();
      expect(snapshot.offline, isFalse);
      expect(snapshot.habits, hasLength(2));
      expect(snapshot.conditions, hasLength(1));
      expect(snapshot.contraindications, hasLength(1));
      expect(
        cache.values.keys,
        containsAll(['habits', 'conditions', 'contraindications']),
      );
    });

    test('offline falls back to the encrypted cache', () async {
      await repository.loadSnapshot();
      gateway.failure = const HealthFailure(
        'offline',
        kind: HealthFailureKind.offline,
      );
      final snapshot = await repository.loadSnapshot();
      expect(snapshot.offline, isTrue);
      expect(snapshot.habits, hasLength(2));
      expect(snapshot.habits.first.title, 'Read 1 page');
      expect(snapshot.conditions.single.conditionName, contains('knee'));
    });

    test('throws HealthFailure when offline and cache is empty', () async {
      gateway.failure = const HealthFailure(
        'offline',
        kind: HealthFailureKind.offline,
      );
      await expectLater(
        repository.loadSnapshot(),
        throwsA(isA<HealthFailure>()),
      );
    });
  });

  group('readiness seam', () {
    test(
      'is null before the first rating, then manual zero-hardware mode',
      () async {
        expect(await repository.readiness(), isNull);
        final saved = await repository.saveSubjective(
          subjective: 4,
          sleepHours: 7.5,
        );
        expect(saved.ringValue, 80);
        final restored = await repository.readiness();
        expect(restored, isA<ManualReadiness>());
        final manual = restored! as ManualReadiness;
        expect(manual.subjective, 4);
        expect(manual.manualSleepHours, 7.5);
      },
    );

    test('records the HealthKit permission verdict across reloads', () async {
      expect(await repository.wearablePermission(), isNull);
      await repository.saveWearablePermission(true);
      expect(await repository.wearablePermission(), isTrue);
      await repository.saveWearablePermission(false);
      expect(await repository.wearablePermission(), isFalse);
    });

    test('clamps out-of-range ratings to 1–5', () async {
      final saved = await repository.saveSubjective(subjective: 9);
      expect(saved.subjective, 5);
    });
  });

  group('trends', () {
    test('maps on-device samples into sleep/HRV series', () async {
      host.samples = [
        {
          'metricType': 'sleep_stage_deep',
          'recordedAtIso': '2026-12-14T23:00:00Z',
          'value': '6.4',
          'source': 'apple_healthkit',
        },
        {
          'metricType': 'hrv_rmssd',
          'recordedAtIso': '2026-12-15T06:00:00Z',
          'value': '48.5',
        },
      ];
      final trends = await repository.loadTrends(
        sinceIso: '2026-12-09T00:00:00Z',
      );
      expect(host.sinceRequests.single, '2026-12-09T00:00:00Z');
      expect(trends, isNotNull);
      expect(trends!.sleepHours.latest, closeTo(6.4, 0.001));
      expect(trends.hrvMs.latest, closeTo(48.5, 0.001));
    });

    test('returns null when the host has no samples', () async {
      expect(
        await repository.loadTrends(sinceIso: '2026-12-09T00:00:00Z'),
        isNull,
      );
    });

    test('host errors surface as HealthFailure', () async {
      host.throwOnSamples = true;
      await expectLater(
        repository.loadTrends(sinceIso: '2026-12-09T00:00:00Z'),
        throwsA(isA<HealthFailure>()),
      );
    });
  });

  group('mutations', () {
    test(
      'createHabit stores the routed snapshot (incubator when full)',
      () async {
        await repository.loadSnapshot();
        final created = await repository.createHabit(
          title: 'Read 1 page',
          pillarId: 'pillar-health',
          anchorEvent: 'Fajr',
          seedAction: 'read 1 physical page',
          targetAction: 'read 20 pages',
        );
        // Two building habits already occupy the cap → backend incubator route.
        expect(created.stage, HabitStage.incubator);
        expect(created.unlockExplanation, isNotNull);
        final snapshot = await repository.loadSnapshot();
        expect(snapshot.habits.first.id, created.id);
      },
    );

    test(
      'activateHabit returns the unchanged incubator snapshot when full',
      () async {
        final incubator = sampleHabit(
          id: 'habit-inc',
          stage: HabitStage.incubator,
          unlockExplanation: const UnlockCriteriaView(
            activeBuilding: 2,
            criteria: 'Unlock when both habits pass 80% stability',
            stabilityThresholdPct: 80,
          ),
        );
        gateway.habits = [...gateway.habits, incubator];
        final result = await repository.activateHabit('habit-inc');
        expect(result.stage, HabitStage.incubator);
        expect(result.unlockExplanation, isNotNull);
      },
    );

    test('logHabit forwards the deterministic client_event_id', () async {
      await repository.loadSnapshot();
      final key = habitCheckInEventId(
        habitId: 'habit-1',
        dateIso: '2026-12-16',
        status: HabitCheckInStatus.done,
      );
      await repository.logHabit(
        habitId: 'habit-1',
        date: '2026-12-16',
        status: 'done',
        clientEventId: key,
      );
      expect(gateway.loggedKeys.single, key);
      expect(gateway.loggedDates.single, '2026-12-16');
      expect(gateway.loggedStatuses.single, 'done');
    });

    test(
      'conditions CRUD writes through the cache and refreshes rules',
      () async {
        await repository.loadSnapshot();
        final created = await repository.createCondition(
          conditionName: 'Exercise-induced asthma',
          category: 'chronic',
        );
        expect(created.conditionName, 'Exercise-induced asthma');
        final updated = await repository.updateCondition(
          created.id,
          active: false,
        );
        expect(updated.active, isFalse);
        await repository.deleteCondition(created.id);
        final snapshot = await repository.loadSnapshot();
        expect(snapshot.conditions, hasLength(1));
      },
    );
  });
}
