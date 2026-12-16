import 'package:api_client/api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_buffer.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_idempotency.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';

import 'task304b_support.dart';

void main() {
  group('regimen wire mapping', () {
    test('SlotGroupKey round-trips backend wire values', () {
      expect(
        SlotGroupKey.fromWire('morning_fasted'),
        SlotGroupKey.morningFasted,
      );
      expect(SlotGroupKey.fromWire('with_lunch'), SlotGroupKey.withLunch);
      expect(SlotGroupKey.fromWire('before_sleep'), SlotGroupKey.beforeSleep);
      expect(SlotGroupKey.fromWire('fixed_time'), SlotGroupKey.fixedTime);
      expect(SlotGroupKey.fromWire('unscheduled'), SlotGroupKey.unscheduled);
      expect(SlotGroupKey.fromWire(null), SlotGroupKey.unscheduled);
      for (final key in SlotGroupKey.values) {
        expect(SlotGroupKey.fromWire(key.wireValue), key);
      }
    });

    test('DoseStatus parses the regimen_logs vocabulary', () {
      expect(DoseStatus.parse('taken'), DoseStatus.taken);
      expect(DoseStatus.parse('late'), DoseStatus.late);
      expect(DoseStatus.parse('skipped'), DoseStatus.skipped);
      expect(DoseStatus.parse('missed'), DoseStatus.missed);
      expect(DoseStatus.parse(null), DoseStatus.pending);
      expect(DoseStatus.taken.isTaken, isTrue);
      expect(DoseStatus.late.isTaken, isTrue);
      expect(DoseStatus.skipped.isTaken, isFalse);
    });

    test('RegimenSlotView maps StackSlotDto fields', () {
      final dto = StackSlotDto(
        activeIngredients: const ['levothyroxine'],
        fastedBufferMin: 45,
        foodRule: 'empty_stomach',
        group: 'morning_fasted',
        name: 'Levothyroxine',
        pillsRemaining: 8,
        regimenId: 'reg-levo',
        regimenType: 'prescription_critical',
        scheduledFor: '2026-12-16T07:00:00.000Z',
        shiftedByConflict: false,
        status: 'taken',
        timingAnchor: 'upon_waking_fasted',
      );
      final view = RegimenSlotView.fromDto(dto);
      expect(view.group, SlotGroupKey.morningFasted);
      expect(view.status, DoseStatus.taken);
      expect(view.isFasted, isTrue);
      expect(view.isCritical, isTrue);
      expect(view.pillsRemaining, 8);
      expect(view.name, 'Levothyroxine');
      expect(view.scheduledFor, isNotNull);
      expect(view.canTake, isFalse);
    });

    test(
      'isFasted mirrors the backend empty-stomach or levothyroxine rule',
      () {
        expect(
          sampleSlot(activeIngredients: const []).isFasted,
          isTrue,
        );
        expect(
          sampleSlot(foodRule: 'any').isFasted,
          isTrue,
        );
        expect(
          sampleSlot(
            foodRule: 'with_fatty_meal',
            activeIngredients: const ['iron'],
          ).isFasted,
          isFalse,
        );
      },
    );

    test('DayStackView.fromDto joins taken logs onto slots', () {
      final stack = DayStackView.fromDto(
        DayStackResponse(
          date: '2026-12-16',
          disclaimer: 'Educational only',
          slots: [
            StackSlotDto(
              group: 'morning_fasted',
              name: 'Levothyroxine',
              regimenId: 'reg-levo',
              regimenType: 'prescription_critical',
              scheduledFor: '2026-12-16T07:00:00.000Z',
              shiftedByConflict: false,
              status: 'taken',
            ),
          ],
        ),
        logs: [
          RegimenLogView(
            id: 'log-1',
            regimenId: 'reg-levo',
            status: DoseStatus.taken,
            scheduledFor: DateTime.utc(2026, 12, 16, 7),
            takenAt: DateTime.utc(2026, 12, 16, 7, 5),
          ),
        ],
      );
      final slot = stack.slots.single;
      expect(slot.status, DoseStatus.taken);
      expect(slot.takenAt, DateTime.utc(2026, 12, 16, 7, 5).toLocal());
      expect(slot.takenAt!.isUtc, isFalse);
    });

    test('groups order Morning Fasted -> With Lunch -> Before Sleep', () {
      final stack = sampleDayStack();
      final groups = stack.groups;
      expect(
        groups.map((g) => g.key).toList(),
        [
          SlotGroupKey.morningFasted,
          SlotGroupKey.withLunch,
          SlotGroupKey.beforeSleep,
        ],
      );
      expect(groups.first.slots.single.name, 'Levothyroxine');
      expect(groups.first.hasPending, isTrue);
      expect(const DayStackView.empty().isEmpty, isTrue);
      expect(const DayStackView.empty().groups, isEmpty);
    });

    test('critical conflict resolution uses the fasted regimen tier', () {
      final stack = sampleDayStack();
      expect(stack.isCriticalConflict(stack.conflicts.single), isTrue);
    });

    test('JSON round-trips through the offline cache shape', () {
      final stack = sampleDayStack(
        withTakenFasted: true,
        withRippleShift: true,
      );
      final restored = DayStackView.fromJson(stack.toJson());
      expect(restored.date, stack.date);
      expect(restored.slots.length, stack.slots.length);
      expect(restored.slots.first.status, DoseStatus.taken);
      expect(restored.slots.first.takenAt, stack.slots.first.takenAt);
      expect(restored.conflicts.single.code, 'ABSORPTION_CONFLICT');
      expect(
        restored.conflicts.single.safeFrom,
        stack.conflicts.single.safeFrom,
      );
      expect(restored.proposals.length, 2);
      expect(restored.rippleShifts.single.newScheduledFor, isNotNull);
    });
  });

  group('fasted buffer math (plan D6, Doc 07 #33)', () {
    test('default 45m and 30-60 clamp mirror the backend', () {
      expect(effectiveFastedBufferMinutes(null), 45);
      expect(effectiveFastedBufferMinutes(0), 30);
      expect(effectiveFastedBufferMinutes(20), 30);
      expect(effectiveFastedBufferMinutes(50), 50);
      expect(effectiveFastedBufferMinutes(90), 60);
    });

    test('fixture #33: 07:00 + 45m -> safe coffee/meal at 07:45', () {
      final safeAt = fastedSafeAt(
        takenAt: DateTime(2026, 12, 16, 7),
        fastedBufferMin: 45,
      );
      expect(safeAt, DateTime(2026, 12, 16, 7, 45));
    });

    test('authoritative instant overrides local math', () {
      expect(
        resolveFastedSafeAt(
          takenAt: DateTime(2026, 12, 16, 7),
          fastedBufferMin: 45,
          authoritativeSafeAt: DateTime(2026, 12, 16, 7, 50),
        ),
        DateTime(2026, 12, 16, 7, 50),
      );
    });

    test('remaining minutes rounds up and never goes negative', () {
      final buffer = sampleBuffer();
      expect(buffer.safeAt, DateTime(2026, 12, 16, 7, 45));
      expect(
        buffer.remainingMinutes(DateTime(2026, 12, 16, 7, 10)),
        35,
      );
      expect(buffer.remaining(DateTime(2026, 12, 16, 8)), Duration.zero);
      expect(buffer.remainingMinutes(DateTime(2026, 12, 16, 8)), 0);
      expect(buffer.isActive(DateTime(2026, 12, 16, 7, 44)), isTrue);
      expect(buffer.isActive(DateTime(2026, 12, 16, 7, 45)), isFalse);
    });

    test('activeRegimenBuffer picks the latest active fasted buffer', () {
      final stack = sampleDayStack(withTakenFasted: true);
      final buffer = activeRegimenBuffer(
        stack,
        now: DateTime(2026, 12, 16, 7, 10),
      );
      expect(buffer, isNotNull);
      expect(buffer!.regimenName, 'Levothyroxine');
      expect(buffer.safeAt, DateTime(2026, 12, 16, 7, 45));
      expect(
        activeRegimenBuffer(stack, now: DateTime(2026, 12, 16, 8)),
        isNull,
      );
      expect(
        activeRegimenBuffer(
          sampleDayStack(),
          now: DateTime(2026, 12, 16, 7, 10),
        ),
        isNull,
      );
    });

    test('authoritative safe instant feeds the derived buffer', () {
      final stack = sampleDayStack(withTakenFasted: true);
      final buffer = activeRegimenBuffer(
        stack,
        now: DateTime(2026, 12, 16, 7, 10),
        authoritativeSafeAt: {
          'reg-levo': DateTime(2026, 12, 16, 8, 5),
        },
      );
      expect(buffer!.safeAt, DateTime(2026, 12, 16, 8, 5));
    });
  });

  group('deterministic dose idempotency key (plan D4)', () {
    test('is stable across calls and distinct per schedule', () {
      final a = regimenDoseEventId(
        regimenId: 'reg-levo',
        scheduledForIso: '2026-12-16T07:00:00.000Z',
      );
      final b = regimenDoseEventId(
        regimenId: 'reg-levo',
        scheduledForIso: '2026-12-16T07:00:00.000Z',
      );
      final c = regimenDoseEventId(
        regimenId: 'reg-levo',
        scheduledForIso: '2026-12-17T07:00:00.000Z',
      );
      final d = regimenDoseEventId(
        regimenId: 'reg-other',
        scheduledForIso: '2026-12-16T07:00:00.000Z',
      );
      expect(a, b);
      expect(a, isNot(c));
      expect(a, isNot(d));
      expect(a, startsWith('rde-'));
      expect(a.length, 20);
    });
  });

  group('lab decimals and trend series (plan D10)', () {
    test('LabNumber parses exact four-decimal strings and formats trimmed', () {
      final value = LabNumber.parse('3.2000');
      expect(value.formatTrimmed(), '3.2');
      expect(value.formatFixed(), '3.2000');
      expect(LabNumber.parse('12.0000').formatTrimmed(), '12');
      expect(LabNumber.parse('-0.5000').formatTrimmed(), '-0.5');
      expect(LabNumber.tryParse('abc'), isNull);
      expect(LabNumber.tryParse(''), isNull);
      expect(
        LabNumber.parse('0.1000')
            .subtract(LabNumber.parse('0.3000'))
            .formatTrimmed(),
        '-0.2',
      );
      expect(
        LabNumber.parse('3.2000').compareTo(LabNumber.parse('4.0000')),
        lessThan(0),
      );
    });

    test('buildLabSeries orders points and computes delta/breach', () {
      final series = buildLabSeries(sampleLabs());
      expect(series.map((s) => s.biomarkerKey), [
        'ferritin',
        'vitamin_d',
        'tsh',
      ]);
      final tsh = series.firstWhere((s) => s.biomarkerKey == 'tsh');
      expect(tsh.points, hasLength(3));
      expect(tsh.latest!.value.formatTrimmed(), '3.2');
      expect(tsh.delta!.formatTrimmed(), '-0.6');
      expect(tsh.direction, TrendDirection.down);
      expect(tsh.outOfRange, isFalse);
      expect(tsh.hasReferenceBand, isTrue);
      expect(tsh.unit, 'mIU/L');
      expect(tsh.nextDueDate, DateTime(2027, 1, 15));

      final vitD = series.firstWhere((s) => s.biomarkerKey == 'vitamin_d');
      expect(vitD.latest!.value.formatTrimmed(), '14');
      expect(vitD.delta!.formatTrimmed(), '-4');
      expect(vitD.outOfRange, isTrue);

      final ferritin = series.firstWhere((s) => s.biomarkerKey == 'ferritin');
      expect(ferritin.points, hasLength(1));
      expect(ferritin.delta, isNull);
      expect(ferritin.direction, TrendDirection.flat);
      expect(ferritin.outOfRange, isFalse);
    });

    test('out-of-range above the upper bound is flagged too', () {
      final series = buildLabSeries([
        LabResultView(
          id: 'x',
          biomarkerKey: 'tsh',
          value: LabNumber.parse('5.1000'),
          refLow: LabNumber.parse('0.4000'),
          refHigh: LabNumber.parse('4.0000'),
        ),
      ]);
      expect(series.single.outOfRange, isTrue);
    });
  });

  group('stock items (plan D11)', () {
    test('fixture #36: 7 pills at a 7-day threshold flags refill due', () {
      final items = buildStockItems(
        sampleRegimens(pillsRemaining: 7),
        sampleDayStack().slots,
      );
      final levo = items.firstWhere((i) => i.regimenId == 'reg-levo');
      expect(levo.pillsRemaining, 7);
      expect(levo.refillDue, isTrue);
      expect(levo.estimatedPackCostEgp, '265.0000');
      expect(levo.daysLeft, 7);
      expect(levo.packSize, 30);
    });

    test('8 pills at a 7-day threshold is not due until a log flags it', () {
      final notDue = buildStockItems(
        sampleRegimens(),
        sampleDayStack().slots,
      );
      expect(
        notDue.firstWhere((i) => i.regimenId == 'reg-levo').refillDue,
        isFalse,
      );
      final flagged = buildStockItems(
        sampleRegimens(),
        sampleDayStack().slots,
        refillDueIds: const {'reg-levo'},
      );
      expect(
        flagged.firstWhere((i) => i.regimenId == 'reg-levo').refillDue,
        isTrue,
      );
    });
  });

  group('format helpers', () {
    test('clock, dates, biomarker labels', () {
      expect(formatClock(DateTime(2026, 12, 16, 7, 5)), '07:05');
      expect(formatShortDate(DateTime(2026, 12, 16)), '2026-12-16');
      expect(
        todayUtcDate(DateTime.utc(2026, 12, 16, 23, 59)),
        '2026-12-16',
      );
      expect(biomarkerLabel('tsh'), 'TSH');
      expect(biomarkerLabel('vitamin_d'), 'Vitamin D');
      expect(biomarkerLabel('free_t4'), 'Free T4');
      expect(biomarkerLabel('custom_marker'), 'Custom Marker');
      expect(dosageSummary('50', 'mcg'), '50 mcg');
    });
  });
}
