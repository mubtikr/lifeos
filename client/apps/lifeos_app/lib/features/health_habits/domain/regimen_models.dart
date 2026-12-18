/// Daily regimen stack view models mapped from the generated TASK-304A
/// regimen/lab DTOs (TASK-304B plan D2–D6, Doc 03 §3.4, Doc 07 §4.5).
///
/// The mappers isolate the wire shape (`StackSlotDto`, `DayStackResponse`,
/// `LogDoseResponse`, lab DTOs) so widgets, controllers and the offline cache
/// never touch generated transport models directly. Every view model carries
/// `toJson`/`fromJson` for the encrypted offline cache (Doc 01 §8-9).
library;

import 'package:api_client/api.dart';
import 'package:meta/meta.dart';

/// Time-window slot groups assigned by the backend's `stack_group` rule
/// (Doc 07 §6.7-59: Morning Fasted, With Lunch, Before Sleep).
enum SlotGroupKey {
  /// Upon waking / post-Fajr, empty stomach (starts the fasted buffer).
  morningFasted,

  /// Lunch / main meal, with fat-soluble vitamins and Omega-3.
  withLunch,

  /// Pre-sleep wind-down (e.g. magnesium).
  beforeSleep,

  /// Fixed-time regimens with an explicit clock anchor.
  fixedTime,

  /// Regimens without a usable timing anchor yet.
  unscheduled;

  /// Maps the backend `group` wire value to its enum member.
  static SlotGroupKey fromWire(String? wire) => switch (wire) {
    'morning_fasted' => SlotGroupKey.morningFasted,
    'with_lunch' => SlotGroupKey.withLunch,
    'before_sleep' => SlotGroupKey.beforeSleep,
    'fixed_time' => SlotGroupKey.fixedTime,
    _ => SlotGroupKey.unscheduled,
  };

  /// Backend wire value for this group.
  String get wireValue => switch (this) {
    SlotGroupKey.morningFasted => 'morning_fasted',
    SlotGroupKey.withLunch => 'with_lunch',
    SlotGroupKey.beforeSleep => 'before_sleep',
    SlotGroupKey.fixedTime => 'fixed_time',
    SlotGroupKey.unscheduled => 'unscheduled',
  };
}

/// One slot's dose status (mirrors `regimen_logs.status`, Doc 07 §2).
enum DoseStatus {
  /// No log exists for this slot yet today.
  pending,

  /// Logged at (or within the late window of) its scheduled instant.
  taken,

  /// Logged after the late window.
  late,

  /// Deliberately skipped.
  skipped,

  /// Marked missed.
  missed;

  /// Parses the wire status; anything unknown is [pending].
  static DoseStatus parse(String? wire) => switch (wire) {
    'taken' => DoseStatus.taken,
    'late' => DoseStatus.late,
    'skipped' => DoseStatus.skipped,
    'missed' => DoseStatus.missed,
    _ => DoseStatus.pending,
  };

  /// Backend wire value.
  String get wireValue => name;

  /// Whether the dose has been logged as taken (on time or late).
  bool get isTaken => this == DoseStatus.taken || this == DoseStatus.late;
}

/// A single scheduled regimen slot for the day.
@immutable
class RegimenSlotView {
  /// Creates a slot view.
  const RegimenSlotView({
    required this.regimenId,
    required this.name,
    required this.regimenType,
    required this.group,
    required this.groupWire,
    required this.scheduledFor,
    required this.status,
    required this.shiftedByConflict,
    this.takenAt,
    this.pillsRemaining,
    this.fastedBufferMin,
    this.foodRule,
    this.timingAnchor,
    this.activeIngredients = const [],
    this.logId,
  });

  /// Maps a generated `StackSlotDto` into the view model.
  factory RegimenSlotView.fromDto(StackSlotDto dto) => RegimenSlotView(
    regimenId: dto.regimenId,
    name: dto.name,
    regimenType: dto.regimenType,
    group: SlotGroupKey.fromWire(dto.group),
    groupWire: dto.group,
    scheduledFor: parseInstant(dto.scheduledFor),
    status: DoseStatus.parse(dto.status),
    shiftedByConflict: dto.shiftedByConflict,
    pillsRemaining: dto.pillsRemaining,
    fastedBufferMin: dto.fastedBufferMin,
    foodRule: dto.foodRule,
    timingAnchor: dto.timingAnchor,
    activeIngredients: List.unmodifiable(dto.activeIngredients),
  );

  /// Restores a slot view from cached JSON.
  factory RegimenSlotView.fromJson(Map<String, Object?> json) =>
      RegimenSlotView(
        regimenId: json['regimen_id']! as String,
        name: json['name']! as String,
        regimenType: json['regimen_type']! as String,
        group: SlotGroupKey.fromWire(json['group'] as String?),
        groupWire: (json['group'] as String?) ?? '',
        scheduledFor: parseInstant(json['scheduled_for'] as String?),
        status: DoseStatus.parse(json['status'] as String?),
        shiftedByConflict: json['shifted_by_conflict'] == true,
        takenAt: parseInstant(json['taken_at'] as String?),
        pillsRemaining: (json['pills_remaining'] as num?)?.toInt(),
        fastedBufferMin: (json['fasted_buffer_min'] as num?)?.toInt(),
        foodRule: json['food_rule'] as String?,
        timingAnchor: json['timing_anchor'] as String?,
        activeIngredients: [
          for (final tag in (json['active_ingredients'] as List?) ?? const [])
            tag.toString(),
        ],
        logId: json['log_id'] as String?,
      );

  /// Owning regimen id.
  final String regimenId;

  /// Regimen display name (e.g. "Levothyroxine").
  final String name;

  /// Urgency tier wire value (`prescription_critical`, `daily_supplement`,
  /// `temporary_course`, `as_needed_prn`).
  final String regimenType;

  /// Grouped time-window key.
  final SlotGroupKey group;

  /// Raw backend `group` value.
  final String groupWire;

  /// Scheduled instant (local wall clock when parsed from wire).
  final DateTime? scheduledFor;

  /// Dose status for the day.
  final DoseStatus status;

  /// True when the backend auto-shifted this slot past a conflict
  /// (`shifted_by_conflict`, fixture #35).
  final bool shiftedByConflict;

  /// When the dose was taken (joined from today's regimen logs).
  final DateTime? takenAt;

  /// Pills left in inventory, when tracked.
  final int? pillsRemaining;

  /// Configured fasted coffee/meal buffer in minutes.
  final int? fastedBufferMin;

  /// Food rule wire value.
  final String? foodRule;

  /// Timing anchor wire value.
  final String? timingAnchor;

  /// Normalised active-ingredient tags.
  final List<String> activeIngredients;

  /// Today's log row id joined from `GET /health/regimens/logs`, used for
  /// undo (DELETE `.../logs/{log_id}`).
  final String? logId;

  /// True for a fasted medication (empty stomach or levothyroxine) — mirrors
  /// the backend's `is_fasted_slot` (pharmacokinetics.rs:181–190).
  bool get isFasted =>
      foodRule == 'empty_stomach' ||
      activeIngredients.contains('levothyroxine');

  /// True when this is a prescription-critical regimen.
  bool get isCritical => regimenType == 'prescription_critical';

  /// Whether the slot still wants a one-tap "take" action.
  bool get canTake => status == DoseStatus.pending;

  /// Whether the slot still wants a "skip" action.
  bool get canSkip => status == DoseStatus.pending;

  /// Whether a logged or skipped dose can be undone.
  bool get canUndo {
    final id = logId;
    return id != null && id.isNotEmpty;
  }

  /// Whether the slot was skipped.
  bool get isSkipped => status == DoseStatus.skipped;

  /// Copy helper: applies [takenAt] to a copy.
  RegimenSlotView copyWithTakenAt(DateTime? takenAt) =>
      copyWith(takenAt: takenAt, clearTakenAt: takenAt == null);

  /// Copy helper with optional status/timestamp/log id overrides.
  RegimenSlotView copyWith({
    DoseStatus? status,
    DateTime? takenAt,
    bool clearTakenAt = false,
    String? logId,
    bool clearLogId = false,
  }) => RegimenSlotView(
    regimenId: regimenId,
    name: name,
    regimenType: regimenType,
    group: group,
    groupWire: groupWire,
    scheduledFor: scheduledFor,
    status: status ?? this.status,
    shiftedByConflict: shiftedByConflict,
    takenAt: clearTakenAt ? null : (takenAt ?? this.takenAt),
    pillsRemaining: pillsRemaining,
    fastedBufferMin: fastedBufferMin,
    foodRule: foodRule,
    timingAnchor: timingAnchor,
    activeIngredients: activeIngredients,
    logId: clearLogId ? null : (logId ?? this.logId),
  );

  /// Serialises for the offline cache.
  Map<String, Object?> toJson() => {
    'regimen_id': regimenId,
    'name': name,
    'regimen_type': regimenType,
    'group': groupWire,
    'scheduled_for': scheduledFor?.toUtc().toIso8601String(),
    'status': status == DoseStatus.pending ? null : status.wireValue,
    'shifted_by_conflict': shiftedByConflict,
    'taken_at': takenAt?.toUtc().toIso8601String(),
    'pills_remaining': pillsRemaining,
    'fasted_buffer_min': fastedBufferMin,
    'food_rule': foodRule,
    'timing_anchor': timingAnchor,
    'active_ingredients': activeIngredients,
    'log_id': logId,
  };
}

/// A non-empty ordered group of slots (Morning Fasted → With Lunch → Before
/// Sleep → Fixed time → Unscheduled).
@immutable
class SlotGroupView {
  /// Creates a group view.
  const SlotGroupView({required this.key, required this.slots});

  /// Group key.
  final SlotGroupKey key;

  /// Slots in this group, ordered by scheduled instant.
  final List<RegimenSlotView> slots;

  /// True when at least one slot is still pending (shows Take All in Slot).
  bool get hasPending => slots.any((slot) => slot.canTake);
}

/// A deterministic absorption conflict detected by the backend guard
/// (fixture #34: `ABSORPTION_CONFLICT`, ≥ 4-hour separation).
@immutable
class ConflictView {
  /// Creates a conflict view.
  const ConflictView({
    required this.code,
    required this.message,
    required this.requiredGapMinutes,
    required this.safeFrom,
    required this.fastedRegimenId,
    required this.fastedRegimenName,
    required this.conflictingRegimenId,
    required this.conflictingRegimenName,
    required this.conflictingIngredients,
  });

  /// Maps a generated `InteractionWarningDto`.
  factory ConflictView.fromDto(InteractionWarningDto dto) => ConflictView(
    code: dto.code,
    message: dto.message,
    requiredGapMinutes: dto.requiredGapMinutes,
    safeFrom: parseInstant(dto.safeFrom),
    fastedRegimenId: dto.fastedRegimenId,
    fastedRegimenName: dto.fastedRegimenName,
    conflictingRegimenId: dto.conflictingRegimenId,
    conflictingRegimenName: dto.conflictingRegimenName,
    conflictingIngredients: List.unmodifiable(dto.conflictingIngredients),
  );

  /// Restores a conflict from cached JSON.
  factory ConflictView.fromJson(Map<String, Object?> json) => ConflictView(
    code: json['code']! as String,
    message: json['message']! as String,
    requiredGapMinutes: (json['required_gap_minutes']! as num).toInt(),
    safeFrom: parseInstant(json['safe_from'] as String?),
    fastedRegimenId: json['fasted_regimen_id']! as String,
    fastedRegimenName: json['fasted_regimen_name']! as String,
    conflictingRegimenId: json['conflicting_regimen_id']! as String,
    conflictingRegimenName: json['conflicting_regimen_name']! as String,
    conflictingIngredients: [
      for (final tag in (json['conflicting_ingredients'] as List?) ?? const [])
        tag.toString(),
    ],
  );

  /// Machine code (`ABSORPTION_CONFLICT`).
  final String code;

  /// Human explanation from the engine.
  final String message;

  /// Required separation minutes (240 = 4 hours).
  final int requiredGapMinutes;

  /// Earliest safe instant for the conflicting item.
  final DateTime? safeFrom;

  /// The fasted regimen's id.
  final String fastedRegimenId;

  /// The fasted regimen's display name.
  final String fastedRegimenName;

  /// The conflicting regimen's id.
  final String conflictingRegimenId;

  /// The conflicting regimen's display name.
  final String conflictingRegimenName;

  /// Ingredients that bind to the fasted medication.
  final List<String> conflictingIngredients;

  /// Serialises for the offline cache.
  Map<String, Object?> toJson() => {
    'code': code,
    'message': message,
    'required_gap_minutes': requiredGapMinutes,
    'safe_from': safeFrom?.toUtc().toIso8601String(),
    'fasted_regimen_id': fastedRegimenId,
    'fasted_regimen_name': fastedRegimenName,
    'conflicting_regimen_id': conflictingRegimenId,
    'conflicting_regimen_name': conflictingRegimenName,
    'conflicting_ingredients': conflictingIngredients,
  };
}

/// A safe-stack proposal computed by the backend (fixture #34: multivitamin +
/// Omega-3 → Lunch, Magnesium → Pre-Sleep).
@immutable
class StackProposalView {
  /// Creates a proposal view.
  const StackProposalView({
    required this.regimenId,
    required this.name,
    required this.proposedAnchor,
    required this.rationale,
    this.proposedTime,
  });

  /// Maps a generated `StackProposalDto`.
  factory StackProposalView.fromDto(StackProposalDto dto) => StackProposalView(
    regimenId: dto.regimenId,
    name: dto.name,
    proposedAnchor: dto.proposedAnchor,
    rationale: dto.rationale,
    proposedTime: parseInstant(dto.proposedTime),
  );

  /// Restores a proposal from cached JSON.
  factory StackProposalView.fromJson(Map<String, Object?> json) =>
      StackProposalView(
        regimenId: json['regimen_id']! as String,
        name: json['name']! as String,
        proposedAnchor: json['proposed_anchor']! as String,
        rationale: json['rationale']! as String,
        proposedTime: parseInstant(json['proposed_time'] as String?),
      );

  /// Regimen id the proposal applies to.
  final String regimenId;

  /// Regimen display name.
  final String name;

  /// Proposed timing-anchor wire value (e.g. `with_main_meal`).
  final String proposedAnchor;

  /// Human rationale from the engine.
  final String rationale;

  /// Proposed instant, when the engine resolved one.
  final DateTime? proposedTime;

  /// Serialises for the offline cache.
  Map<String, Object?> toJson() => {
    'regimen_id': regimenId,
    'name': name,
    'proposed_anchor': proposedAnchor,
    'rationale': rationale,
    'proposed_time': proposedTime?.toUtc().toIso8601String(),
  };
}

/// A late-dose ripple shift persisted by the backend (fixture #35: Limitless
/// Man shifts 13:00 → 14:30 with `shifted_by_conflict = true`).
@immutable
class RippleShiftView {
  /// Creates a ripple shift view.
  const RippleShiftView({
    required this.regimenId,
    required this.name,
    this.originalScheduledFor,
    this.newScheduledFor,
  });

  /// Maps a generated `RippleShiftDto`.
  factory RippleShiftView.fromDto(RippleShiftDto dto) => RippleShiftView(
    regimenId: dto.regimenId,
    name: dto.name,
    originalScheduledFor: parseInstant(dto.originalScheduledFor),
    newScheduledFor: parseInstant(dto.newScheduledFor),
  );

  /// Restores a ripple shift from cached JSON.
  factory RippleShiftView.fromJson(Map<String, Object?> json) =>
      RippleShiftView(
        regimenId: json['regimen_id']! as String,
        name: json['name']! as String,
        originalScheduledFor: parseInstant(
          json['original_scheduled_for'] as String?,
        ),
        newScheduledFor: parseInstant(json['new_scheduled_for'] as String?),
      );

  /// Shifted regimen id.
  final String regimenId;

  /// Shifted regimen display name.
  final String name;

  /// Original scheduled instant before the shift.
  final DateTime? originalScheduledFor;

  /// New safe scheduled instant (`taken_at + 4h`).
  final DateTime? newScheduledFor;

  /// Serialises for the offline cache.
  Map<String, Object?> toJson() => {
    'regimen_id': regimenId,
    'name': name,
    'original_scheduled_for': originalScheduledFor?.toUtc().toIso8601String(),
    'new_scheduled_for': newScheduledFor?.toUtc().toIso8601String(),
  };
}

/// The complete deterministic day stack returned by
/// `GET /api/v1/health/regimens/stack`.
@immutable
class DayStackView {
  /// Creates a day stack view.
  const DayStackView({
    required this.date,
    required this.disclaimer,
    required this.slots,
    required this.conflicts,
    required this.proposals,
    required this.rippleShifts,
  });

  /// An empty stack (no regimens yet today).
  const DayStackView.empty()
    : date = '',
      disclaimer = '',
      slots = const [],
      conflicts = const [],
      proposals = const [],
      rippleShifts = const [];

  /// Maps a generated `DayStackResponse`, joining [logs] for `takenAt`.
  factory DayStackView.fromDto(
    DayStackResponse dto, {
    List<RegimenLogView> logs = const [],
  }) {
    final base = DayStackView(
      date: dto.date,
      disclaimer: dto.disclaimer,
      slots: List.unmodifiable([
        for (final slot in dto.slots) RegimenSlotView.fromDto(slot),
      ]),
      conflicts: List.unmodifiable([
        for (final conflict in dto.conflicts) ConflictView.fromDto(conflict),
      ]),
      proposals: List.unmodifiable([
        for (final proposal in dto.proposals)
          StackProposalView.fromDto(proposal),
      ]),
      rippleShifts: List.unmodifiable([
        for (final shift in dto.rippleShifts) RippleShiftView.fromDto(shift),
      ]),
    );
    return logs.isEmpty ? base : base.joinLogs(logs);
  }

  /// Restores a day stack from cached JSON.
  factory DayStackView.fromJson(Map<String, Object?> json) => DayStackView(
    date: (json['date'] as String?) ?? '',
    disclaimer: (json['disclaimer'] as String?) ?? '',
    slots: [
      for (final slot in (json['slots'] as List?) ?? const [])
        RegimenSlotView.fromJson(
          Map<String, Object?>.from(slot! as Map),
        ),
    ],
    conflicts: [
      for (final conflict in (json['conflicts'] as List?) ?? const [])
        ConflictView.fromJson(
          Map<String, Object?>.from(conflict! as Map),
        ),
    ],
    proposals: [
      for (final proposal in (json['proposals'] as List?) ?? const [])
        StackProposalView.fromJson(
          Map<String, Object?>.from(proposal! as Map),
        ),
    ],
    rippleShifts: [
      for (final shift in (json['ripple_shifts'] as List?) ?? const [])
        RippleShiftView.fromJson(
          Map<String, Object?>.from(shift! as Map),
        ),
    ],
  );

  /// Returns a copy whose slots carry `takenAt` and `logId` joined from
  /// [logs].
  DayStackView joinLogs(List<RegimenLogView> logs) {
    final takenAtByRegimen = <String, DateTime>{};
    final logIdByRegimen = <String, String>{};
    for (final log in logs) {
      final id = log.id;
      if (id != null && id.isNotEmpty) {
        logIdByRegimen[log.regimenId] = id;
      }
      if (!log.status.isTaken) continue;
      final at = (log.takenAt ?? log.scheduledFor)?.toLocal();
      if (at == null) continue;
      final current = takenAtByRegimen[log.regimenId];
      if (current == null || at.isAfter(current)) {
        takenAtByRegimen[log.regimenId] = at;
      }
    }
    return DayStackView(
      date: date,
      disclaimer: disclaimer,
      slots: List.unmodifiable([
        for (final slot in slots)
          slot.copyWith(
            takenAt: slot.status.isTaken
                ? (takenAtByRegimen[slot.regimenId] ?? slot.takenAt)
                : null,
            clearTakenAt: !slot.status.isTaken,
            logId: logIdByRegimen[slot.regimenId],
            clearLogId: !logIdByRegimen.containsKey(slot.regimenId),
          ),
      ]),
      conflicts: conflicts,
      proposals: proposals,
      rippleShifts: rippleShifts,
    );
  }

  /// ISO date the stack was computed for.
  final String date;

  /// Server-provided educational disclaimer line.
  final String disclaimer;

  /// All scheduled slots for the day.
  final List<RegimenSlotView> slots;

  /// Active absorption conflicts.
  final List<ConflictView> conflicts;

  /// Safe-stack proposals for conflicted regimens.
  final List<StackProposalView> proposals;

  /// Persisted late-dose ripple shifts.
  final List<RippleShiftView> rippleShifts;

  /// True when there is nothing to schedule yet.
  bool get isEmpty => slots.isEmpty && conflicts.isEmpty && proposals.isEmpty;

  /// Ordered non-empty groups (Morning Fasted → With Lunch → Before Sleep →
  /// Fixed time → Unscheduled), each sorted by scheduled instant.
  List<SlotGroupView> get groups {
    const order = [
      SlotGroupKey.morningFasted,
      SlotGroupKey.withLunch,
      SlotGroupKey.beforeSleep,
      SlotGroupKey.fixedTime,
      SlotGroupKey.unscheduled,
    ];
    final result = <SlotGroupView>[];
    for (final key in order) {
      final inGroup =
          [
            for (final slot in slots)
              if (slot.group == key) slot,
          ]..sort((a, b) {
            final left = a.scheduledFor;
            final right = b.scheduledFor;
            if (left == null && right == null) return 0;
            if (left == null) return 1;
            if (right == null) return -1;
            return left.compareTo(right);
          });
      if (inGroup.isNotEmpty) {
        result.add(SlotGroupView(key: key, slots: List.unmodifiable(inGroup)));
      }
    }
    return result;
  }

  /// Finds the first slot for [regimenId].
  RegimenSlotView? slotFor(String regimenId) {
    for (final slot in slots) {
      if (slot.regimenId == regimenId) return slot;
    }
    return null;
  }

  /// True when the conflict involves a prescription-critical fasted regimen —
  /// rendered with Coral Crimson (`statusUrgent`); otherwise Warm Tangerine
  /// (`statusWarning`) per Doc 01 §3-C and plan D9.
  bool isCriticalConflict(ConflictView conflict) {
    final slot = slotFor(conflict.fastedRegimenId);
    return slot?.isCritical ?? false;
  }

  /// Serialises for the offline cache.
  Map<String, Object?> toJson() => {
    'date': date,
    'disclaimer': disclaimer,
    'slots': [for (final slot in slots) slot.toJson()],
    'conflicts': [for (final conflict in conflicts) conflict.toJson()],
    'proposals': [for (final proposal in proposals) proposal.toJson()],
    'ripple_shifts': [for (final shift in rippleShifts) shift.toJson()],
  };
}

/// A persisted dose log row from `GET /api/v1/health/regimens/logs`.
///
/// The day-stack join uses it to recover `takenAt` for a slot that was logged
/// earlier today (so the fasted buffer survives an app restart).
@immutable
class RegimenLogView {
  /// Creates a log view.
  const RegimenLogView({
    required this.regimenId,
    required this.status,
    this.id,
    this.scheduledFor,
    this.takenAt,
    this.shiftedByConflict = false,
    this.notes,
  });

  /// Maps a generated `RegimenLogDto`.
  factory RegimenLogView.fromDto(RegimenLogDto dto) => RegimenLogView(
    id: dto.id,
    regimenId: dto.regimenId,
    status: DoseStatus.parse(dto.status),
    scheduledFor: parseInstant(dto.scheduledFor),
    takenAt: parseInstant(dto.takenAt),
    shiftedByConflict: dto.shiftedByConflict,
    notes: dto.notes,
  );

  /// Log UUID.
  final String? id;

  /// Owning regimen id.
  final String regimenId;

  /// Logged status.
  final DoseStatus status;

  /// Scheduled instant.
  final DateTime? scheduledFor;

  /// When the dose was taken.
  final DateTime? takenAt;

  /// Whether this log was auto-shifted past a conflict.
  final bool shiftedByConflict;

  /// Optional note.
  final String? notes;
}

/// One logged dose outcome from `POST .../logs` (fixture #36: pills 8 → 7
/// flags `refill_due`; fixture #33: `safe_coffee_meal_at = 07:45`).
@immutable
class RegimenLogOutcome {
  /// Creates a log outcome.
  const RegimenLogOutcome({
    required this.regimenId,
    required this.persisted,
    required this.status,
    required this.refillDue,
    required this.refillThresholdDays,
    this.pillsRemaining,
    this.safeCoffeeMealAt,
    this.takenAt,
    this.rippleShifts = const [],
    this.offlineQueued = false,
  });

  /// Maps a generated `LogDoseResponse`.
  factory RegimenLogOutcome.fromDto(
    String regimenId,
    LogDoseResponse dto,
  ) => RegimenLogOutcome(
    regimenId: regimenId,
    persisted: dto.persisted,
    status: DoseStatus.parse(dto.log.status),
    refillDue: dto.refillDue,
    refillThresholdDays: dto.refillThresholdDays,
    pillsRemaining: dto.pillsRemaining,
    safeCoffeeMealAt: parseInstant(dto.safeCoffeeMealAt),
    takenAt:
        parseInstant(dto.log.takenAt) ?? parseInstant(dto.log.scheduledFor),
    rippleShifts: [
      for (final shift in dto.rippleShifts) RippleShiftView.fromDto(shift),
    ],
  );

  /// True when the log was queued locally because the device is offline.
  final bool offlineQueued;

  /// The logged regimen's id.
  final String regimenId;

  /// True when a fresh log was written (false = idempotent replay).
  final bool persisted;

  /// Logged status (`taken` or `late`).
  final DoseStatus status;

  /// True when stock crossed the refill threshold (fixture #36).
  final bool refillDue;

  /// Refill threshold days configured on the regimen.
  final int refillThresholdDays;

  /// Remaining pills after the decrement, when tracked.
  final int? pillsRemaining;

  /// Authoritative fasted coffee/meal safe instant, when the dose was fasted.
  final DateTime? safeCoffeeMealAt;

  /// When the dose was taken.
  final DateTime? takenAt;

  /// Any late-dose ripple shifts persisted by this log.
  final List<RippleShiftView> rippleShifts;
}

/// A regimen row from `POST /health/regimens` / `PATCH` / `POST /restock`.
@immutable
class RegimenView {
  /// Creates a regimen view.
  const RegimenView({
    required this.id,
    required this.name,
    required this.regimenType,
    required this.active,
    required this.brandConsistencyRequired,
    this.activeIngredients = const [],
    this.dosageAmount,
    this.dosageUnit,
    this.timingAnchor,
    this.foodRule,
    this.fastedBufferMin,
    this.pillsRemaining,
    this.packSize,
    this.refillThresholdDays,
    this.estimatedPackCostEgp,
  });

  /// Maps a generated `RegimenDto`.
  factory RegimenView.fromDto(RegimenDto dto) => RegimenView(
    id: dto.id,
    name: dto.name,
    regimenType: dto.regimenType,
    active: dto.active,
    brandConsistencyRequired: dto.brandConsistencyRequired,
    activeIngredients: List.unmodifiable(dto.activeIngredients),
    dosageAmount: dto.dosageAmount,
    dosageUnit: dto.dosageUnit,
    timingAnchor: dto.timingAnchor,
    foodRule: dto.foodRule,
    fastedBufferMin: dto.fastedBufferMin,
    pillsRemaining: dto.pillsRemaining,
    packSize: dto.packSize,
    refillThresholdDays: dto.refillThresholdDays,
    estimatedPackCostEgp: dto.estimatedPackCostEgp,
  );

  /// Regimen UUID.
  final String id;

  /// Display name.
  final String name;

  /// Urgency tier wire value.
  final String regimenType;

  /// Whether the regimen is active.
  final bool active;

  /// Whether brand consistency is required.
  final bool brandConsistencyRequired;

  /// Normalised active-ingredient tags.
  final List<String> activeIngredients;

  /// Dosage amount decimal string (`NUMERIC(10,3)`).
  final String? dosageAmount;

  /// Dosage unit label.
  final String? dosageUnit;

  /// Timing anchor wire value.
  final String? timingAnchor;

  /// Food rule wire value.
  final String? foodRule;

  /// Fasted buffer minutes.
  final int? fastedBufferMin;

  /// Pills remaining.
  final int? pillsRemaining;

  /// Pack size.
  final int? packSize;

  /// Refill threshold days.
  final int? refillThresholdDays;

  /// Estimated pack cost (exact decimal string, `NUMERIC(18,4)`).
  final String? estimatedPackCostEgp;
}

/// A stock/refill row for the Regimen & Labs stock counter (plan D11,
/// fixture #36).
@immutable
class StockItemView {
  /// Creates a stock item view.
  const StockItemView({
    required this.regimenId,
    required this.name,
    required this.refillDue,
    this.pillsRemaining,
    this.packSize,
    this.refillThresholdDays,
    this.estimatedPackCostEgp,
    this.dosesPerDay = 1,
  });

  /// Regimen UUID.
  final String regimenId;

  /// Display name.
  final String name;

  /// True when a refill is due (crossed threshold or flagged by the server).
  final bool refillDue;

  /// Pills left in inventory.
  final int? pillsRemaining;

  /// Pills per pack.
  final int? packSize;

  /// Refill threshold days.
  final int? refillThresholdDays;

  /// Estimated pack cost — exact decimal string (`NUMERIC(18,4)`).
  final String? estimatedPackCostEgp;

  /// Today's scheduled slots for this regimen (minimum 1), used to estimate
  /// days left when the threshold is not known yet.
  final int dosesPerDay;

  /// True when the row has any stock metadata worth rendering.
  bool get hasStock =>
      pillsRemaining != null || refillDue || estimatedPackCostEgp != null;

  /// Estimated whole days of supply left, when a count and daily dose exist.
  int? get daysLeft {
    final pills = pillsRemaining;
    if (pills == null) return null;
    return pills ~/ (dosesPerDay < 1 ? 1 : dosesPerDay);
  }
}

/// Builds the stock counter rows from active regimens, today's slots and
/// in-session refill flags (plan D11).
List<StockItemView> buildStockItems(
  List<RegimenView> regimens,
  List<RegimenSlotView> slots, {
  Set<String> refillDueIds = const {},
}) {
  final dosesByRegimen = <String, int>{};
  final pillsByRegimen = <String, int>{};
  for (final slot in slots) {
    dosesByRegimen[slot.regimenId] = (dosesByRegimen[slot.regimenId] ?? 0) + 1;
    final pills = slot.pillsRemaining;
    if (pills != null) pillsByRegimen[slot.regimenId] = pills;
  }
  final items = <StockItemView>[];
  for (final regimen in regimens) {
    final pills = regimen.pillsRemaining ?? pillsByRegimen[regimen.id];
    final threshold = regimen.refillThresholdDays;
    final thresholdDue =
        pills != null && threshold != null && pills <= threshold;
    final item = StockItemView(
      regimenId: regimen.id,
      name: regimen.name,
      refillDue: refillDueIds.contains(regimen.id) || thresholdDue,
      pillsRemaining: pills,
      packSize: regimen.packSize,
      refillThresholdDays: threshold,
      estimatedPackCostEgp: regimen.estimatedPackCostEgp,
      dosesPerDay: dosesByRegimen[regimen.id] ?? 1,
    );
    if (item.hasStock) items.add(item);
  }
  return items;
}

/// Parses an ISO-8601 instant as a local [DateTime] (fixture tests pass
/// explicit offsets; local display uses the device zone).
DateTime? parseInstant(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;
  return parsed.isUtc ? parsed.toLocal() : parsed;
}

/// Parses a `YYYY-MM-DD` civil date.
DateTime? parseCivilDate(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}
