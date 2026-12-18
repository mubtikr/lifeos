/// Shared fakes and fixtures for the TASK-304B Regimen & Labs suites.
///
/// Fixtures mirror Doc 07 §4.5 #33–36: Levothyroxine 50mcg logged 07:00 with a
/// 45m fasted buffer → safe coffee/meal 07:45; Limitless Man (calcium, iron,
/// magnesium, zinc, vitamin_d) conflict → ≥4h lunch proposal; late-dose
/// 10:30 ripple shifting Limitless Man 13:00 → 14:30; refill 8 → 7 with
/// threshold 7 flags `refill_due`. Test-only: no production file imports this.
library;

import 'package:lifeos_app/features/health_habits/application/lab_trends_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_buffer_activity_host.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_gateway.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_buffer.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';

/// Fixed fixture day (local wall clock).
final DateTime regimenFixtureDay = DateTime(2026, 12, 16);

/// Fixed fixture "now" at 07:10 — 35 minutes before the 07:45 safe minute.
final DateTime regimenFixtureNow = DateTime(2026, 12, 16, 7, 10);

/// Builds a slot fixture.
RegimenSlotView sampleSlot({
  String regimenId = 'reg-levo',
  String name = 'Levothyroxine',
  String regimenType = 'prescription_critical',
  SlotGroupKey group = SlotGroupKey.morningFasted,
  DateTime? scheduledFor,
  DoseStatus status = DoseStatus.pending,
  DateTime? takenAt,
  bool shiftedByConflict = false,
  int? pillsRemaining = 8,
  int? fastedBufferMin = 45,
  String? foodRule = 'empty_stomach',
  String? timingAnchor = 'upon_waking_fasted',
  List<String> activeIngredients = const ['levothyroxine'],
}) => RegimenSlotView(
  regimenId: regimenId,
  name: name,
  regimenType: regimenType,
  group: group,
  groupWire: group.wireValue,
  scheduledFor: scheduledFor ?? DateTime(2026, 12, 16, 7),
  status: status,
  shiftedByConflict: shiftedByConflict,
  takenAt: takenAt,
  pillsRemaining: pillsRemaining,
  fastedBufferMin: fastedBufferMin,
  foodRule: foodRule,
  timingAnchor: timingAnchor,
  activeIngredients: activeIngredients,
);

/// The three-slot day stack fixture (Morning Fasted, With Lunch, Before
/// Sleep) matching Doc 07 §4.5 #33–35.
DayStackView sampleDayStack({
  bool withTakenFasted = false,
  DateTime? fastedTakenAt,
  bool withConflict = true,
  bool withProposals = true,
  bool withRippleShift = false,
  bool lateDose = false,
}) {
  final takenAt = fastedTakenAt ?? DateTime(2026, 12, 16, 7);
  final slots = [
    sampleSlot(
      status: withTakenFasted || lateDose
          ? DoseStatus.taken
          : DoseStatus.pending,
      takenAt: withTakenFasted || lateDose ? takenAt : null,
      scheduledFor: DateTime(2026, 12, 16, 7),
    ),
    sampleSlot(
      regimenId: 'reg-multi',
      name: 'Limitless Man',
      regimenType: 'daily_supplement',
      group: SlotGroupKey.withLunch,
      scheduledFor: lateDose
          ? DateTime(2026, 12, 16, 14, 30)
          : DateTime(2026, 12, 16, 13),
      shiftedByConflict: lateDose,
      pillsRemaining: 30,
      fastedBufferMin: null,
      foodRule: 'with_fatty_meal',
      timingAnchor: 'with_main_meal',
      activeIngredients: const [
        'calcium',
        'iron',
        'magnesium',
        'zinc',
        'vitamin_d',
      ],
    ),
    sampleSlot(
      regimenId: 'reg-mag',
      name: 'Magnesium',
      regimenType: 'daily_supplement',
      group: SlotGroupKey.beforeSleep,
      scheduledFor: DateTime(2026, 12, 16, 22),
      pillsRemaining: 20,
      fastedBufferMin: null,
      foodRule: 'any',
      timingAnchor: 'before_sleep',
      activeIngredients: const ['magnesium'],
    ),
  ];
  const conflict = ConflictView(
    code: 'ABSORPTION_CONFLICT',
    message: 'Limitless Man binds Levothyroxine — separate by at least 4h.',
    requiredGapMinutes: 240,
    safeFrom: null,
    fastedRegimenId: 'reg-levo',
    fastedRegimenName: 'Levothyroxine',
    conflictingRegimenId: 'reg-multi',
    conflictingRegimenName: 'Limitless Man',
    conflictingIngredients: ['calcium', 'iron', 'magnesium', 'zinc'],
  );
  final resolvedConflict = ConflictView(
    code: conflict.code,
    message: conflict.message,
    requiredGapMinutes: conflict.requiredGapMinutes,
    safeFrom: DateTime(
      2026,
      12,
      16,
      lateDose ? 14 : 11,
      lateDose ? 30 : 0,
    ),
    fastedRegimenId: conflict.fastedRegimenId,
    fastedRegimenName: conflict.fastedRegimenName,
    conflictingRegimenId: conflict.conflictingRegimenId,
    conflictingRegimenName: conflict.conflictingRegimenName,
    conflictingIngredients: conflict.conflictingIngredients,
  );
  final proposals = [
    const StackProposalView(
      regimenId: 'reg-multi',
      name: 'Limitless Man',
      proposedAnchor: 'with_main_meal',
      rationale:
          'Fat-soluble vitamins absorb with the main meal, safe >4h '
          'after Levothyroxine.',
    ),
    const StackProposalView(
      regimenId: 'reg-mag',
      name: 'Magnesium',
      proposedAnchor: 'before_sleep',
      rationale: 'Supports sleep latency, separated from Levothyroxine.',
    ),
  ];
  return DayStackView(
    date: '2026-12-16',
    disclaimer:
        'Educational safety check based on standard guidelines — always '
        'confirm dosing changes with your doctor or pharmacist.',
    slots: slots,
    conflicts: withConflict ? [resolvedConflict] : const [],
    proposals: withProposals ? proposals : const [],
    rippleShifts: withRippleShift
        ? [
            RippleShiftView(
              regimenId: 'reg-multi',
              name: 'Limitless Man',
              originalScheduledFor: DateTime(2026, 12, 16, 13),
              newScheduledFor: DateTime(2026, 12, 16, 14, 30),
            ),
          ]
        : const [],
  );
}

/// Regimen rows matching the stack fixture.
List<RegimenView> sampleRegimens({
  int pillsRemaining = 8,
  int refillThresholdDays = 7,
  String? packCost = '265.0000',
}) => [
  RegimenView(
    id: 'reg-levo',
    name: 'Levothyroxine',
    regimenType: 'prescription_critical',
    active: true,
    brandConsistencyRequired: true,
    activeIngredients: const ['levothyroxine'],
    dosageAmount: '50',
    dosageUnit: 'mcg',
    timingAnchor: 'upon_waking_fasted',
    foodRule: 'empty_stomach',
    fastedBufferMin: 45,
    pillsRemaining: pillsRemaining,
    packSize: 30,
    refillThresholdDays: refillThresholdDays,
    estimatedPackCostEgp: packCost,
  ),
  const RegimenView(
    id: 'reg-multi',
    name: 'Limitless Man',
    regimenType: 'daily_supplement',
    active: true,
    brandConsistencyRequired: false,
    activeIngredients: ['calcium', 'iron', 'magnesium', 'zinc', 'vitamin_d'],
    timingAnchor: 'with_main_meal',
    foodRule: 'with_fatty_meal',
    pillsRemaining: 30,
    packSize: 60,
    refillThresholdDays: 7,
  ),
  const RegimenView(
    id: 'reg-mag',
    name: 'Magnesium',
    regimenType: 'daily_supplement',
    active: true,
    brandConsistencyRequired: false,
    activeIngredients: ['magnesium'],
    timingAnchor: 'before_sleep',
    foodRule: 'any',
    pillsRemaining: 20,
    packSize: 60,
    refillThresholdDays: 7,
  ),
];

/// Lab panel rows: TSH trending down in range, Vitamin D out of range
/// (breach), Ferritin a single in-range point.
List<LabResultView> sampleLabs({bool withBreach = true}) => [
  LabResultView(
    id: 'lab-tsh-1',
    biomarkerKey: 'tsh',
    panelName: 'Thyroid Panel',
    value: LabNumber.parse('4.1000'),
    unit: 'mIU/L',
    refLow: LabNumber.parse('0.4000'),
    refHigh: LabNumber.parse('4.0000'),
    testedAt: DateTime(2026, 10, 1, 9),
    nextDueDate: DateTime(2027, 1, 15),
  ),
  LabResultView(
    id: 'lab-tsh-2',
    biomarkerKey: 'tsh',
    panelName: 'Thyroid Panel',
    value: LabNumber.parse('3.8000'),
    unit: 'mIU/L',
    refLow: LabNumber.parse('0.4000'),
    refHigh: LabNumber.parse('4.0000'),
    testedAt: DateTime(2026, 11, 1, 9),
    nextDueDate: DateTime(2027, 1, 15),
  ),
  LabResultView(
    id: 'lab-tsh-3',
    biomarkerKey: 'tsh',
    panelName: 'Thyroid Panel',
    value: LabNumber.parse('3.2000'),
    unit: 'mIU/L',
    refLow: LabNumber.parse('0.4000'),
    refHigh: LabNumber.parse('4.0000'),
    testedAt: DateTime(2026, 12, 1, 9),
    nextDueDate: DateTime(2027, 1, 15),
  ),
  LabResultView(
    id: 'lab-vitd-1',
    biomarkerKey: 'vitamin_d',
    panelName: 'Vitamin Panel',
    value: LabNumber.parse(withBreach ? '18.0000' : '42.0000'),
    unit: 'ng/mL',
    refLow: LabNumber.parse('30.0000'),
    refHigh: LabNumber.parse('100.0000'),
    testedAt: DateTime(2026, 11, 20, 9),
    nextDueDate: DateTime(2027, 2, 20),
  ),
  LabResultView(
    id: 'lab-vitd-2',
    biomarkerKey: 'vitamin_d',
    panelName: 'Vitamin Panel',
    value: LabNumber.parse(withBreach ? '14.0000' : '48.0000'),
    unit: 'ng/mL',
    refLow: LabNumber.parse('30.0000'),
    refHigh: LabNumber.parse('100.0000'),
    testedAt: DateTime(2026, 12, 10, 9),
    nextDueDate: DateTime(2027, 2, 20),
  ),
  LabResultView(
    id: 'lab-ferritin-1',
    biomarkerKey: 'ferritin',
    panelName: 'Iron Panel',
    value: LabNumber.parse('45.0000'),
    unit: 'ng/mL',
    refLow: LabNumber.parse('30.0000'),
    refHigh: LabNumber.parse('400.0000'),
    testedAt: DateTime(2026, 12, 12, 9),
  ),
];

/// Canned Doctor Summary response.
LabSummaryView sampleSummary() => const LabSummaryView(
  markdown:
      '| Biomarker | Panel | Value | Unit | Reference | Tested | Next due |\n'
      '| --- | --- | --- | --- | --- | --- | --- |\n'
      '| TSH | Thyroid Panel | 3.2 | mIU/L | 0.4–4.0 | 2026-12-01 | 2027-01-15 |',
  disclaimer:
      'Educational tracking only — not medical advice. Always confirm '
      'changes with your doctor or pharmacist.',
);

/// Convenience populated state for fixtures/goldens.
RegimenStackPopulated sampleRegimenState({
  DayStackView? stack,
  List<RegimenView>? regimens,
  List<LabResultView>? labs,
  RegimenBufferView? buffer,
  Set<String> refillDueIds = const {},
  bool labsFailed = false,
}) => RegimenStackPopulated(
  stack: stack ?? sampleDayStack(),
  regimens: regimens ?? sampleRegimens(),
  labs: labs ?? sampleLabs(),
  buffer: buffer,
  refillDueIds: refillDueIds,
  labsFailed: labsFailed,
);

/// An empty populated state (Card 4 / horizon scenes hide themselves).
RegimenStackPopulated emptyRegimenState() => const RegimenStackPopulated(
  stack: DayStackView.empty(),
  regimens: [],
  labs: [],
  buffer: null,
  refillDueIds: {},
  labsFailed: false,
);

/// Active buffer fixture: Levothyroxine logged 07:00 → safe 07:45.
RegimenBufferView sampleBuffer({DateTime? now}) {
  final takenAt = DateTime(2026, 12, 16, 7);
  return RegimenBufferView(
    regimenId: 'reg-levo',
    regimenName: 'Levothyroxine',
    takenAt: takenAt,
    safeAt: fastedSafeAt(takenAt: takenAt, fastedBufferMin: 45),
  );
}

/// A populated/offline state carrying the sample buffer.
RegimenStackPopulated sampleBufferState({DateTime? now}) => sampleRegimenState(
  stack: sampleDayStack(withTakenFasted: true),
  buffer: sampleBuffer(now: now),
);

/// Fake [RegimenGateway] recording every call.
class FakeRegimenGateway implements RegimenGateway {
  DayStackView stack = sampleDayStack();
  List<RegimenLogView> dayLogs = const [];
  List<RegimenView> regimens = sampleRegimens();
  List<LabResultView> labs = sampleLabs();
  LabSummaryView summary = sampleSummary();
  bool labsEmpty = false;
  bool summaryFails = false;

  Object? failure;
  Object? labsFailure;
  Object? logFailure;

  final List<
    ({
      String regimenId,
      String clientEventId,
      String action,
      String scheduledFor,
      String? takenAt,
    })
  >
  logDoseCalls = [];
  final List<({String regimenId, String proposedAnchor})> anchorPatches = [];
  final List<({String regimenId, int pillsAdded})> restockCalls = [];
  final List<Map<String, Object?>> createRegimenCalls = [];
  final List<({String regimenId, Map<String, Object?> body})> updateCalls = [];
  final List<Map<String, Object?>> createLabCalls = [];
  final List<({String regimenId, String logId})> deleteDoseCalls = [];
  final List<String> deleteRegimenCalls = [];
  final List<({String labId, Map<String, Object?> body})> updateLabCalls = [];
  final List<String> deleteLabCalls = [];
  final List<String> summaryLanguages = [];
  int stackCalls = 0;
  int labsCalls = 0;
  int summaryCalls = 0;

  void _maybeFail(Object? error) {
    if (error != null) Error.throwWithStackTrace(error, StackTrace.current);
  }

  @override
  Future<DayStackView> dayStack({String? date}) async {
    _maybeFail(failure);
    stackCalls += 1;
    return stack;
  }

  @override
  Future<List<RegimenLogView>> logs({String? date}) async {
    _maybeFail(failure);
    return dayLogs;
  }

  @override
  Future<List<RegimenView>> listRegimens({bool? active}) async {
    _maybeFail(failure);
    return regimens;
  }

  @override
  Future<RegimenLogOutcome> logDose({
    required String regimenId,
    required String clientEventId,
    required String action,
    required String scheduledFor,
    String? takenAt,
    String? notes,
  }) async {
    _maybeFail(logFailure ?? failure);
    logDoseCalls.add((
      regimenId: regimenId,
      clientEventId: clientEventId,
      action: action,
      scheduledFor: scheduledFor,
      takenAt: takenAt,
    ));
    final slot = stack.slotFor(regimenId);
    final takenAtDate = DateTime.tryParse(takenAt ?? '')?.toLocal();
    final isFasted = slot?.isFasted ?? false;
    final threshold = regimens
        .where((r) => r.id == regimenId)
        .map((r) => r.refillThresholdDays)
        .firstOrNull;
    final pills = regimens
        .where((r) => r.id == regimenId)
        .map((r) => r.pillsRemaining)
        .firstOrNull;
    final nextPills = pills == null ? null : (pills > 0 ? pills - 1 : 0);
    final refillDue =
        nextPills != null && threshold != null && nextPills <= threshold;
    // Simulate the server marking the slot taken with its exact timestamp so
    // the next `dayStack` refresh reflects the logged dose.
    if (slot != null && takenAtDate != null) {
      stack = DayStackView(
        date: stack.date,
        disclaimer: stack.disclaimer,
        slots: [
          for (final s in stack.slots)
            if (s.regimenId == regimenId && s.group == slot.group)
              RegimenSlotView(
                regimenId: s.regimenId,
                name: s.name,
                regimenType: s.regimenType,
                group: s.group,
                groupWire: s.groupWire,
                scheduledFor: s.scheduledFor,
                status: DoseStatus.taken,
                shiftedByConflict: s.shiftedByConflict,
                takenAt: takenAtDate,
                pillsRemaining: nextPills ?? s.pillsRemaining,
                fastedBufferMin: s.fastedBufferMin,
                foodRule: s.foodRule,
                timingAnchor: s.timingAnchor,
                activeIngredients: s.activeIngredients,
              )
            else
              s,
        ],
        conflicts: stack.conflicts,
        proposals: stack.proposals,
        rippleShifts: stack.rippleShifts,
      );
    }
    return RegimenLogOutcome(
      regimenId: regimenId,
      persisted: true,
      status: DoseStatus.taken,
      refillDue: refillDue,
      refillThresholdDays: threshold ?? 7,
      pillsRemaining: nextPills,
      takenAt: takenAtDate,
      safeCoffeeMealAt: isFasted && takenAtDate != null
          ? fastedSafeAt(
              takenAt: takenAtDate,
              fastedBufferMin: slot?.fastedBufferMin,
            )
          : null,
    );
  }

  @override
  Future<void> deleteDoseLog({
    required String regimenId,
    required String logId,
  }) async {
    _maybeFail(failure);
    deleteDoseCalls.add((regimenId: regimenId, logId: logId));
    stack = DayStackView(
      date: stack.date,
      disclaimer: stack.disclaimer,
      slots: [
        for (final slot in stack.slots)
          if (slot.regimenId == regimenId)
            slot.copyWith(status: DoseStatus.pending, clearTakenAt: true)
          else
            slot,
      ],
      conflicts: stack.conflicts,
      proposals: stack.proposals,
      rippleShifts: stack.rippleShifts,
    );
  }

  @override
  Future<void> deleteRegimen(String regimenId) async {
    _maybeFail(failure);
    deleteRegimenCalls.add(regimenId);
    regimens = [
      for (final regimen in regimens)
        if (regimen.id != regimenId) regimen,
    ];
    stack = DayStackView(
      date: stack.date,
      disclaimer: stack.disclaimer,
      slots: [
        for (final slot in stack.slots)
          if (slot.regimenId != regimenId) slot,
      ],
      conflicts: [
        for (final conflict in stack.conflicts)
          if (conflict.fastedRegimenId != regimenId &&
              conflict.conflictingRegimenId != regimenId)
            conflict,
      ],
      proposals: [
        for (final proposal in stack.proposals)
          if (proposal.regimenId != regimenId) proposal,
      ],
      rippleShifts: [
        for (final ripple in stack.rippleShifts)
          if (ripple.regimenId != regimenId) ripple,
      ],
    );
  }

  @override
  Future<RegimenView> applyTimingAnchor({
    required String regimenId,
    required String proposedAnchor,
  }) async {
    _maybeFail(failure);
    anchorPatches.add((
      regimenId: regimenId,
      proposedAnchor: proposedAnchor,
    ));
    return regimens.firstWhere((r) => r.id == regimenId);
  }

  @override
  Future<RegimenView> restock({
    required String regimenId,
    required int pillsAdded,
  }) async {
    _maybeFail(failure);
    restockCalls.add((regimenId: regimenId, pillsAdded: pillsAdded));
    regimens = [
      for (final r in regimens)
        if (r.id == regimenId)
          RegimenView(
            id: r.id,
            name: r.name,
            regimenType: r.regimenType,
            active: r.active,
            brandConsistencyRequired: r.brandConsistencyRequired,
            activeIngredients: r.activeIngredients,
            dosageAmount: r.dosageAmount,
            dosageUnit: r.dosageUnit,
            timingAnchor: r.timingAnchor,
            foodRule: r.foodRule,
            fastedBufferMin: r.fastedBufferMin,
            pillsRemaining: (r.pillsRemaining ?? 0) + pillsAdded,
            packSize: r.packSize,
            refillThresholdDays: r.refillThresholdDays,
            estimatedPackCostEgp: r.estimatedPackCostEgp,
          )
        else
          r,
    ];
    return regimens.firstWhere((r) => r.id == regimenId);
  }

  @override
  Future<RegimenView> createRegimen({
    required String name,
    required String regimenType,
    List<String>? activeIngredients,
    String? dosageAmount,
    String? dosageUnit,
    String? timingAnchor,
    String? foodRule,
    int? fastedBufferMin,
    bool? brandConsistencyRequired,
    int? pillsRemaining,
    int? packSize,
    int? refillThresholdDays,
    String? estimatedPackCostEgp,
  }) async {
    _maybeFail(failure);
    createRegimenCalls.add({
      'name': name,
      'regimen_type': regimenType,
      'active_ingredients': activeIngredients,
      'dosage_amount': dosageAmount,
      'dosage_unit': dosageUnit,
      'timing_anchor': timingAnchor,
      'food_rule': foodRule,
      'fasted_buffer_min': fastedBufferMin,
      'pills_remaining': pillsRemaining,
      'pack_size': packSize,
      'refill_threshold_days': refillThresholdDays,
      'estimated_pack_cost_egp': estimatedPackCostEgp,
    });
    return RegimenView(
      id: 'reg-new',
      name: name,
      regimenType: regimenType,
      active: true,
      brandConsistencyRequired: brandConsistencyRequired ?? false,
      activeIngredients: activeIngredients ?? const [],
      dosageAmount: dosageAmount,
      dosageUnit: dosageUnit,
      timingAnchor: timingAnchor,
      foodRule: foodRule,
      fastedBufferMin: fastedBufferMin,
      pillsRemaining: pillsRemaining,
      packSize: packSize,
      refillThresholdDays: refillThresholdDays,
      estimatedPackCostEgp: estimatedPackCostEgp,
    );
  }

  @override
  Future<RegimenView> updateRegimen(
    String regimenId, {
    String? name,
    String? regimenType,
    List<String>? activeIngredients,
    String? dosageAmount,
    String? dosageUnit,
    String? timingAnchor,
    String? foodRule,
    int? fastedBufferMin,
    int? pillsRemaining,
    int? packSize,
    int? refillThresholdDays,
    String? estimatedPackCostEgp,
    bool? active,
  }) async {
    _maybeFail(failure);
    updateCalls.add((
      regimenId: regimenId,
      body: {
        if (name != null) 'name': name,
        if (regimenType != null) 'regimen_type': regimenType,
        if (activeIngredients != null) 'active_ingredients': activeIngredients,
        if (dosageAmount != null) 'dosage_amount': dosageAmount,
        if (dosageUnit != null) 'dosage_unit': dosageUnit,
        if (timingAnchor != null) 'timing_anchor': timingAnchor,
        if (foodRule != null) 'food_rule': foodRule,
        if (fastedBufferMin != null) 'fasted_buffer_min': fastedBufferMin,
        if (pillsRemaining != null) 'pills_remaining': pillsRemaining,
        if (packSize != null) 'pack_size': packSize,
        if (refillThresholdDays != null)
          'refill_threshold_days': refillThresholdDays,
        if (estimatedPackCostEgp != null)
          'estimated_pack_cost_egp': estimatedPackCostEgp,
        if (active != null) 'active': active,
      },
    ));
    return regimens.firstWhere((r) => r.id == regimenId);
  }

  @override
  Future<List<LabResultView>> listLabs({
    String? biomarker,
    String? panel,
  }) async {
    _maybeFail(labsFailure ?? failure);
    labsCalls += 1;
    if (labsEmpty) return const [];
    return labs;
  }

  @override
  Future<LabResultView> createLabResult({
    required String biomarkerKey,
    String? panelName,
    String? value,
    String? unit,
    String? refLow,
    String? refHigh,
    String? testedAt,
    String? nextDueDate,
    String? notes,
  }) async {
    _maybeFail(failure);
    createLabCalls.add({
      'biomarker_key': biomarkerKey,
      'panel_name': panelName,
      'value': value,
      'unit': unit,
      'ref_low': refLow,
      'ref_high': refHigh,
      'tested_at': testedAt,
      'next_due_date': nextDueDate,
      'notes': notes,
    });
    return LabResultView(
      id: 'lab-new',
      biomarkerKey: biomarkerKey,
      panelName: panelName,
      value: LabNumber.tryParse(value),
      unit: unit,
      refLow: LabNumber.tryParse(refLow),
      refHigh: LabNumber.tryParse(refHigh),
    );
  }

  @override
  Future<LabResultView> updateLabResult(
    String labId, {
    String? biomarkerKey,
    String? panelName,
    String? value,
    String? unit,
    String? refLow,
    String? refHigh,
    String? testedAt,
    String? nextDueDate,
    String? notes,
  }) async {
    _maybeFail(labsFailure ?? failure);
    updateLabCalls.add((
      labId: labId,
      body: {
        if (biomarkerKey != null) 'biomarker_key': biomarkerKey,
        if (panelName != null) 'panel_name': panelName,
        if (value != null) 'value': value,
        if (unit != null) 'unit': unit,
        if (refLow != null) 'ref_low': refLow,
        if (refHigh != null) 'ref_high': refHigh,
        if (testedAt != null) 'tested_at': testedAt,
        if (nextDueDate != null) 'next_due_date': nextDueDate,
        if (notes != null) 'notes': notes,
      },
    ));
    final existing = labs.firstWhere((lab) => lab.id == labId);
    final updated = existing.copyWith(
      biomarkerKey: biomarkerKey,
      panelName: panelName,
      value: LabNumber.tryParse(value) ?? existing.value,
      unit: unit,
      refLow: LabNumber.tryParse(refLow) ?? existing.refLow,
      refHigh: LabNumber.tryParse(refHigh) ?? existing.refHigh,
      testedAt: DateTime.tryParse(testedAt ?? '') ?? existing.testedAt,
      nextDueDate: DateTime.tryParse(nextDueDate ?? ''),
      notes: notes,
    );
    labs = [
      for (final lab in labs)
        if (lab.id == labId) updated else lab,
    ];
    return updated;
  }

  @override
  Future<void> deleteLabResult(String labId) async {
    _maybeFail(labsFailure ?? failure);
    deleteLabCalls.add(labId);
    labs = [
      for (final lab in labs)
        if (lab.id != labId) lab,
    ];
  }

  @override
  Future<LabSummaryView> labSummary({String language = 'en'}) async {
    if (summaryFails) throw StateError('summary unavailable');
    _maybeFail(failure);
    summaryCalls += 1;
    summaryLanguages.add(language);
    return summary;
  }
}

/// Records every Live Activity host call (plan D8).
class FakeRegimenBufferActivityHost implements RegimenBufferActivityHost {
  final List<({String regimenName, DateTime safeAt})> starts = [];
  int endCalls = 0;

  @override
  Future<void> startRegimenBuffer({
    required String regimenName,
    required DateTime safeAt,
  }) async {
    starts.add((regimenName: regimenName, safeAt: safeAt));
  }

  @override
  Future<void> endRegimenBuffer() async {
    endCalls += 1;
  }
}

/// Pins the regimen controller to one state (goldens / widget tests).
class FixedRegimenStackController extends RegimenStackController {
  FixedRegimenStackController(this.value);

  final RegimenStackState value;

  @override
  Future<RegimenStackState> build() async => value;
}

/// Pins the Doctor Summary controller to one state.
class FixedLabSummaryController extends LabSummaryController {
  FixedLabSummaryController(this.value);

  final LabSummaryState value;

  @override
  Future<LabSummaryState> build() async => value;
}
