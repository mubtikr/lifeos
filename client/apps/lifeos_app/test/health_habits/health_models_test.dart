import 'package:api_client/api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_capacity.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/health_decimal.dart';
import 'package:lifeos_app/features/health_habits/domain/health_platform_support.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';

import 'task303b_support.dart';

void main() {
  group('ExactDecimal', () {
    test('parses and formats NUMERIC(5,2) strings exactly', () {
      expect(ExactDecimal.parse('81.73').format(), '81.73');
      expect(ExactDecimal.parse('88').format(), '88.00');
      expect(ExactDecimal.parse('81.7').format(), '81.70');
      expect(ExactDecimal.fromInt(81).format(), '81.00');
      expect(ExactDecimal.parse('81.73').format(fractionDigits: 1), '81.7');
      expect(ExactDecimal.parse('-3.05').format(), '-3.05');
    });

    test('compares without floating-point drift', () {
      expect(
        ExactDecimal.parse('88.00').compareTo(ExactDecimal.parse('81.00')),
        greaterThan(0),
      );
      expect(
        ExactDecimal.parse('81.73'),
        ExactDecimal.parse('81.73'),
      );
      expect(ExactDecimal.parse('81.73').wholePart, 81);
    });

    test('rejects malformed input', () {
      expect(ExactDecimal.tryParse('abc'), isNull);
      expect(ExactDecimal.tryParse(''), isNull);
      expect(ExactDecimal.tryParse(null), isNull);
      expect(() => ExactDecimal.parse('1.2.3'), throwsFormatException);
    });
  });

  group('Habit models', () {
    test('maps HabitDto and round-trips through the cache JSON shape', () {
      final dto = HabitDto(
        active: true,
        anchorEvent: 'Fajr',
        archived: false,
        id: 'habit-1',
        momentumScore: '81.73',
        pillarId: 'pillar-health',
        progression: ProgressionDto(
          consecutiveMisses: 1,
          consistency14dPct: '85.71',
          continuousTargetDays: 2,
          nextStage: 'sprout',
          sproutVolumeIncreaseMaxPct: 50,
          sproutVolumeIncreaseMinPct: 25,
        ),
        seedAction: 'read 1 physical page',
        stage: 'seed',
        targetAction: 'read 20 pages',
        title: 'Read 1 page',
        today: HabitTodayDto(date: DateTime.utc(2026, 12, 12)),
        unlockExplanation: UnlockCriteriaDto(
          activeBuilding: 2,
          code: 'incubator_capacity_cap',
          continuousTargetDays: 0,
          criteria: 'Unlock when both habits pass 80% stability',
          stabilityThresholdPct: 80,
        ),
      );
      final habit = HabitCard.fromDto(dto);
      expect(habit.stage, HabitStage.seed);
      expect(habit.momentumScore, dec('81.73'));
      expect(habit.progression.consistency14dPct, dec('85.71'));
      expect(habit.progression.nextStage, HabitStage.sprout);
      expect(habit.progression.needsFrictionAudit, isFalse);
      expect(habit.unlockExplanation?.stabilityThresholdPct, 80);

      final rehydrated = HabitCard.fromJson(habit.toJson())!;
      expect(rehydrated.id, habit.id);
      expect(rehydrated.title, habit.title);
      expect(rehydrated.stage, habit.stage);
      expect(rehydrated.momentumScore, habit.momentumScore);
      expect(rehydrated.progression.consecutiveMisses, 1);
      expect(rehydrated.unlockExplanation?.activeBuilding, 2);
    });

    test('two consecutive misses trigger the friction audit flag', () {
      expect(
        sampleHabit(consecutiveMisses: 1).progression.needsFrictionAudit,
        isFalse,
      );
      expect(
        sampleHabit(consecutiveMisses: 2).progression.needsFrictionAudit,
        isTrue,
      );
    });

    test('HabitStage building vs maintenance vs incubator', () {
      expect(HabitStage.seed.isBuilding, isTrue);
      expect(HabitStage.sprout.isBuilding, isTrue);
      expect(HabitStage.rooted.isBuilding, isTrue);
      expect(HabitStage.incubator.isBuilding, isFalse);
      expect(HabitStage.maintenance.isBuilding, isFalse);
      expect(HabitStage.maintenance.isMaintenance, isTrue);
      expect(HabitStage.fromWire('unknown'), HabitStage.incubator);
    });
  });

  group('CapacityView', () {
    test('counts only seed/sprout/rooted habits against the cap of 2', () {
      expect(CapacityView.maxActiveBuilding, 2);
      final one = CapacityView.fromHabits([
        sampleHabit(),
        sampleHabit(id: 'h2', stage: HabitStage.incubator),
        sampleHabit(id: 'h3', stage: HabitStage.maintenance),
      ]);
      expect(one.activeBuilding, 1);
      expect(one.isFull, isFalse);
      final two = CapacityView.fromHabits([
        sampleHabit(),
        sampleHabit(id: 'h2', stage: HabitStage.rooted),
        sampleHabit(id: 'h3', stage: HabitStage.incubator),
      ]);
      expect(two.activeBuilding, 2);
      expect(two.isFull, isTrue);
      expect(two.displayedCount, 2);
    });
  });

  group('Check-in idempotency key', () {
    test('is deterministic per habit/date/status', () {
      final first = habitCheckInEventId(
        habitId: 'habit-1',
        dateIso: '2026-12-16',
        status: HabitCheckInStatus.done,
      );
      final repeat = habitCheckInEventId(
        habitId: 'habit-1',
        dateIso: '2026-12-16',
        status: HabitCheckInStatus.done,
      );
      final otherStatus = habitCheckInEventId(
        habitId: 'habit-1',
        dateIso: '2026-12-16',
        status: HabitCheckInStatus.grace,
      );
      expect(first, repeat);
      expect(first, isNot(otherStatus));
      expect(first, startsWith('hci-'));
    });
  });

  group('Readiness states', () {
    test('manual readiness maps 1–5 to a ring value and round-trips', () {
      const state = ManualReadiness(subjective: 4, manualSleepHours: 7.5);
      expect(state.ringValue, 80);
      final json = state.toJson();
      final restored = ManualReadiness.fromJson(json)!;
      expect(restored.subjective, 4);
      expect(restored.manualSleepHours, 7.5);
      expect(const ManualReadiness(subjective: 9).clampedSubjective, 5);
    });

    test('calibrating readiness clamps day 1–7 and has no ring value', () {
      const state = CalibratingReadiness(day: 3);
      expect(state.ringValue, isNull);
      expect(state.clampedDay, 3);
      expect(const CalibratingReadiness(day: 0).clampedDay, 1);
      expect(const CalibratingReadiness(day: 12).clampedDay, 7);
    });

    test('component weights sum to 100 in both modes', () {
      int sum(List<ReadinessComponent> rows) =>
          rows.fold(0, (acc, row) => acc + row.weightPct);
      expect(sum(ComputedReadiness.fullComponents), 100);
      expect(sum(ComputedReadiness.calibrationComponents), 100);
      const computed = ComputedReadiness(
        score: 84,
        isCalibrating: false,
        calibratingDay: null,
        components: ComputedReadiness.fullComponents,
        anomalies: [ReadinessAnomaly.sleepDeprivation],
      );
      expect(computed.ringValue, 84);
      expect(computed.clampedScore, 84);
    });
  });

  group('Condition models', () {
    test('round-trips ConditionCard and ContraindicationCard wire shapes', () {
      final condition = sampleCondition();
      final restored = ConditionCard.fromJson(condition.toJson())!;
      expect(restored.id, condition.id);
      expect(restored.safetyConstraints, ['no_high_impact_running']);
      expect(restored.active, isTrue);
      final rule = sampleContraindication();
      final restoredRule = ContraindicationCard.fromJson(rule.toJson())!;
      expect(restoredRule.key, 'no_high_impact_running');
      expect(knownSafetyConstraintKeys, contains('no_high_impact_running'));
    });
  });

  group('Trend mapping', () {
    test('aggregates sleep stages per night and collects HRV points', () {
      final trends = mapSamplesToTrends([
        {
          'metricType': 'sleep_stage_deep',
          'recordedAtIso': '2026-12-14T23:10:00Z',
          'value': '1.5',
          'source': 'apple_healthkit',
        },
        {
          'metricType': 'sleep_stage_rem',
          'recordedAtIso': '2026-12-15T01:20:00Z',
          'value': '1.8',
          'source': 'apple_healthkit',
        },
        {
          'metricType': 'hrv_rmssd',
          'recordedAtIso': '2026-12-15T06:00:00Z',
          'value': '52.4',
          'source': 'apple_healthkit',
        },
        {
          'metricType': 'steps',
          'recordedAtIso': '2026-12-15T10:00:00Z',
          'value': '8000',
        },
      ])!;
      expect(trends.sleepHours.points, hasLength(1));
      expect(trends.sleepHours.latest, closeTo(3.3, 0.001));
      expect(trends.hrvMs.points, hasLength(1));
      expect(trends.hrvMs.latest, closeTo(52.4, 0.001));
      expect(trends.observedSource, 'apple_healthkit');
      expect(trends.hasData, isTrue);
    });

    test('excludes awake stages and groups nights by local noon', () {
      final lateLocal = DateTime(2026, 12, 14, 23, 10);
      final earlyLocal = DateTime(2026, 12, 15, 1, 20);
      final trends = mapSamplesToTrends([
        {
          'metricType': 'sleep_stage_core',
          'recordedAtIso': lateLocal.toIso8601String(),
          'value': '2.0',
        },
        {
          'metricType': 'sleep_stage_awake',
          'recordedAtIso': lateLocal
              .add(const Duration(minutes: 30))
              .toIso8601String(),
          'value': '0.5',
        },
        {
          'metricType': 'sleep_stage_rem',
          'recordedAtIso': earlyLocal.toIso8601String(),
          'value': '1.5',
        },
      ])!;
      expect(trends.sleepHours.points, hasLength(1));
      // Awake (0.5 h) is excluded; core 2.0 + rem 1.5 = 3.5 h.
      expect(trends.sleepHours.latest, closeTo(3.5, 0.001));
    });

    test('changePct is null for single-sample series and zero baseline', () {
      final single = TrendSeries(
        points: [TrendPoint(at: DateTime.utc(2026, 12, 15), value: 7)],
      );
      expect(single.changePct, isNull);
      final zeroBaseline = TrendSeries(
        points: [
          TrendPoint(at: DateTime.utc(2026, 12, 14), value: 0),
          TrendPoint(at: DateTime.utc(2026, 12, 15), value: 5),
        ],
      );
      expect(zeroBaseline.changePct, isNull);
      final rising = TrendSeries(
        points: [
          TrendPoint(at: DateTime.utc(2026, 12, 14), value: 50),
          TrendPoint(at: DateTime.utc(2026, 12, 15), value: 55),
        ],
      );
      expect(rising.changePct, closeTo(10, 0.001));
    });

    test('returns null when nothing recognizable exists', () {
      expect(mapSamplesToTrends(const []), isNull);
      expect(
        mapSamplesToTrends([
          {'metricType': 'steps', 'recordedAtIso': '2026-12-15', 'value': '5'},
        ]),
        isNull,
      );
    });
  });

  group('Platform support', () {
    test('HealthKit is iOS-only', () {
      expect(
        HealthPlatformSupport.resolve(
          const PlatformCapabilities(platform: TargetPlatform.iOS),
        ).usesHealthKit,
        isTrue,
      );
      expect(
        HealthPlatformSupport.resolve(
          const PlatformCapabilities(platform: TargetPlatform.macOS),
        ).usesHealthKit,
        isFalse,
      );
      expect(
        HealthPlatformSupport.resolve(
          const PlatformCapabilities(platform: TargetPlatform.android),
        ).usesHealthKit,
        isFalse,
      );
    });
  });
}
