/// Regimen & Labs section state (TASK-304B plan D2–D12).
///
/// Sealed states keep all five mandatory faces explicit (Doc 01 §8-9): the
/// Regimen & Labs sub-tab, the Today Home Card 4 slot section and the Temporal
/// Horizon buffer pill all read this controller.
library;

import 'package:lifeos_app/features/health_habits/data/regimen_buffer_activity_host.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_buffer.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'regimen_stack_controller.g.dart';

/// Default pills added by a 1-tap restock when the regimen has no pack size.
const int defaultRestockPills = 30;

/// One of the section's five mandated faces.
sealed class RegimenStackState {
  const RegimenStackState();
}

/// Calm obsidian shimmer skeletons matching the real card geometry.
final class RegimenStackLoading extends RegimenStackState {
  /// Creates the loading face.
  const RegimenStackLoading();
}

/// No regimen or lab data yet — purposeful guidance plus one CTA.
final class RegimenStackEmpty extends RegimenStackState {
  /// Creates the empty face.
  const RegimenStackEmpty();
}

/// Nothing could be loaded and nothing was cached.
final class RegimenStackError extends RegimenStackState {
  /// Creates the error face.
  const RegimenStackError();
}

/// Shared data fields for the populated and offline faces.
sealed class RegimenStackData extends RegimenStackState {
  /// Creates the data face.
  const RegimenStackData({
    required this.stack,
    required this.regimens,
    required this.labs,
    required this.buffer,
    required this.refillDueIds,
    required this.labsFailed,
    this.pendingGroupKeys = const {},
    this.pendingRegimenIds = const {},
    this.actionInFlight = false,
  });

  /// The deterministic day stack.
  final DayStackView stack;

  /// Active regimen rows (stock metadata).
  final List<RegimenView> regimens;

  /// Flat lab rows for every biomarker.
  final List<LabResultView> labs;

  /// The currently active fasted coffee/meal buffer, when one is running.
  final RegimenBufferView? buffer;

  /// Regimen ids flagged `refill_due` by a dose log this session.
  final Set<String> refillDueIds;

  /// True when the labs fetch failed (the lab card shows its own error face).
  final bool labsFailed;

  /// Slot groups whose take-all fan-out is currently in flight.
  final Set<SlotGroupKey> pendingGroupKeys;

  /// Regimen ids whose single-dose log is currently in flight (double-tap
  /// guard, Doc 07 §6.7-59).
  final Set<String> pendingRegimenIds;

  /// True while an Auto-Space / Restock / sheet mutation is in flight.
  final bool actionInFlight;

  /// Stock counter rows (plan D11).
  List<StockItemView> get stockItems => buildStockItems(
    regimens,
    stack.slots,
    refillDueIds: refillDueIds,
  );

  /// Ordered trend series for the lab cards (plan D10).
  List<LabSeries> get labSeries => buildLabSeries(labs);

  /// True when nothing exists on either the stack or the labs side.
  bool get isEmpty => stack.isEmpty && regimens.isEmpty && labs.isEmpty;

  /// Returns a copy with selected fields replaced.
  RegimenStackData copyWith({
    DayStackView? stack,
    List<RegimenView>? regimens,
    List<LabResultView>? labs,
    RegimenBufferView? buffer,
    bool clearBuffer = false,
    Set<String>? refillDueIds,
    bool? labsFailed,
    Set<SlotGroupKey>? pendingGroupKeys,
    Set<String>? pendingRegimenIds,
    bool? actionInFlight,
  });
}

/// The designed, online state.
final class RegimenStackPopulated extends RegimenStackData {
  /// Creates the populated face.
  const RegimenStackPopulated({
    required super.stack,
    required super.regimens,
    required super.labs,
    required super.buffer,
    required super.refillDueIds,
    required super.labsFailed,
    super.pendingGroupKeys,
    super.pendingRegimenIds,
    super.actionInFlight,
  });

  @override
  RegimenStackPopulated copyWith({
    DayStackView? stack,
    List<RegimenView>? regimens,
    List<LabResultView>? labs,
    RegimenBufferView? buffer,
    bool clearBuffer = false,
    Set<String>? refillDueIds,
    bool? labsFailed,
    Set<SlotGroupKey>? pendingGroupKeys,
    Set<String>? pendingRegimenIds,
    bool? actionInFlight,
  }) => RegimenStackPopulated(
    stack: stack ?? this.stack,
    regimens: regimens ?? this.regimens,
    labs: labs ?? this.labs,
    buffer: clearBuffer ? null : (buffer ?? this.buffer),
    refillDueIds: refillDueIds ?? this.refillDueIds,
    labsFailed: labsFailed ?? this.labsFailed,
    pendingGroupKeys: pendingGroupKeys ?? this.pendingGroupKeys,
    pendingRegimenIds: pendingRegimenIds ?? this.pendingRegimenIds,
    actionInFlight: actionInFlight ?? this.actionInFlight,
  );
}

/// Cached data is serving while the network is unavailable.
final class RegimenStackOffline extends RegimenStackData {
  /// Creates the offline face.
  const RegimenStackOffline({
    required super.stack,
    required super.regimens,
    required super.labs,
    required super.buffer,
    required super.refillDueIds,
    required super.labsFailed,
    super.pendingGroupKeys,
    super.pendingRegimenIds,
    super.actionInFlight,
  });

  @override
  RegimenStackOffline copyWith({
    DayStackView? stack,
    List<RegimenView>? regimens,
    List<LabResultView>? labs,
    RegimenBufferView? buffer,
    bool clearBuffer = false,
    Set<String>? refillDueIds,
    bool? labsFailed,
    Set<SlotGroupKey>? pendingGroupKeys,
    Set<String>? pendingRegimenIds,
    bool? actionInFlight,
  }) => RegimenStackOffline(
    stack: stack ?? this.stack,
    regimens: regimens ?? this.regimens,
    labs: labs ?? this.labs,
    buffer: clearBuffer ? null : (buffer ?? this.buffer),
    refillDueIds: refillDueIds ?? this.refillDueIds,
    labsFailed: labsFailed ?? this.labsFailed,
    pendingGroupKeys: pendingGroupKeys ?? this.pendingGroupKeys,
    pendingRegimenIds: pendingRegimenIds ?? this.pendingRegimenIds,
    actionInFlight: actionInFlight ?? this.actionInFlight,
  );
}

/// Loads and mutates the Regimen & Labs section.
@Riverpod(keepAlive: true)
class RegimenStackController extends _$RegimenStackController {
  /// Authoritative `safe_coffee_meal_at` instants returned by today's logs.
  final Map<String, DateTime> _authoritativeSafeAt = {};

  /// Regimen ids flagged `refill_due` by dose logs this session.
  final Set<String> _refillDueIds = {};

  @override
  Future<RegimenStackState> build() async {
    final next = await _load();
    // Reconcile the Fasted Buffer Live Activity with the stack on load: start
    // or refresh it when a buffer is active, otherwise end any stale activity
    // left from an earlier launch (safeAt lapsed while the app was closed).
    // A failed stack load keeps whatever activity the system shows rather
    // than cancelling an active countdown on a transient network error.
    if (next is! RegimenStackError) {
      await _syncBufferActivityFor(
        next is RegimenStackData ? next.buffer : null,
      );
    }
    return next;
  }

  Future<RegimenStackState> _load() async {
    final repository = await ref.watch(regimenRepositoryProvider.future);
    final date = todayLocalDate(DateTime.now());
    try {
      final snapshot = await repository.loadStack(date: date);
      var labs = const <LabResultView>[];
      var labsFailed = false;
      try {
        final labSnapshot = await repository.loadLabs();
        labs = labSnapshot.results;
      } on Object {
        labsFailed = true;
      }
      final now = DateTime.now();
      final buffer = activeRegimenBuffer(
        snapshot.stack,
        now: now,
        authoritativeSafeAt: _authoritativeSafeAt,
      );
      if (snapshot.offline) {
        return RegimenStackOffline(
          stack: snapshot.stack,
          regimens: snapshot.regimens,
          labs: labs,
          buffer: buffer,
          refillDueIds: Set.unmodifiable(_refillDueIds),
          labsFailed: labsFailed,
        );
      }
      if (snapshot.stack.isEmpty &&
          snapshot.regimens.isEmpty &&
          labs.isEmpty &&
          !labsFailed) {
        return const RegimenStackEmpty();
      }
      return RegimenStackPopulated(
        stack: snapshot.stack,
        regimens: snapshot.regimens,
        labs: labs,
        buffer: buffer,
        refillDueIds: Set.unmodifiable(_refillDueIds),
        labsFailed: labsFailed,
      );
    } on Object {
      return const RegimenStackError();
    }
  }

  /// Re-loads the stack + labs in place so session-scoped authoritative
  /// instants and refill flags survive the refresh (no notifier recreate).
  Future<void> refresh() async {
    final next = await _load();
    if (!ref.mounted) return;
    state = AsyncData(next);
  }

  Future<RegimenRepository> _repository() =>
      ref.read(regimenRepositoryProvider.future);

  void _recordOutcomes(List<RegimenLogOutcome> outcomes) {
    for (final outcome in outcomes) {
      if (outcome.refillDue) _refillDueIds.add(outcome.regimenId);
      final safeAt = outcome.safeCoffeeMealAt;
      if (safeAt != null) {
        _authoritativeSafeAt[outcome.regimenId] = safeAt;
      }
    }
  }

  Future<void> _syncBufferActivity() async {
    final current = state.value;
    if (current is! RegimenStackData) return;
    await _syncBufferActivityFor(current.buffer);
  }

  Future<void> _syncBufferActivityFor(RegimenBufferView? buffer) async {
    final host = ref.read(regimenBufferActivityHostProvider);
    if (buffer == null) {
      await host.endRegimenBuffer();
      return;
    }
    await host.startRegimenBuffer(
      regimenName: buffer.regimenName,
      safeAt: buffer.safeAt,
    );
  }

  /// Logs one slot's dose with its deterministic idempotency key.
  ///
  /// A per-regimen in-flight guard makes a double-tap while the request is
  /// pending a no-op (Doc 07 §6.7-59), on top of the deterministic key.
  Future<bool> take(RegimenSlotView slot) => _logDose(slot);

  /// "Take All in Slot": fans out one idempotent log per pending slot (D4).
  Future<bool> takeAll(SlotGroupView group) async {
    final current = state.value;
    if (current is RegimenStackData) {
      state = AsyncData(
        current.copyWith(
          pendingGroupKeys: {...current.pendingGroupKeys, group.key},
        ),
      );
    }
    var ok = true;
    try {
      final repository = await _repository();
      final outcomes = await repository.takeAllInSlot(
        group,
        takenAt: DateTime.now(),
      );
      _recordOutcomes(outcomes);
    } on Object {
      ok = false;
    }
    await refresh();
    await _syncBufferActivity();
    return ok;
  }

  /// One-tap "Auto-Space Safely": applies every safe-stack proposal's anchor
  /// and re-renders the timeline from the refreshed stack (D5).
  Future<bool> autoSpaceSafely() async {
    final current = state.value;
    if (current is! RegimenStackData || current.stack.proposals.isEmpty) {
      return false;
    }
    try {
      final repository = await _repository();
      await repository.autoSpaceSafely(current.stack.proposals);
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Restocks a regimen by [pillsAdded] pills.
  Future<bool> restock({
    required String regimenId,
    required int pillsAdded,
  }) async {
    try {
      final repository = await _repository();
      await repository.restock(regimenId: regimenId, pillsAdded: pillsAdded);
      _refillDueIds.remove(regimenId);
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Creates a regimen and refreshes the stack.
  Future<bool> createRegimen({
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
    try {
      final repository = await _repository();
      await repository.createRegimen(
        name: name,
        regimenType: regimenType,
        activeIngredients: activeIngredients,
        dosageAmount: dosageAmount,
        dosageUnit: dosageUnit,
        timingAnchor: timingAnchor,
        foodRule: foodRule,
        fastedBufferMin: fastedBufferMin,
        brandConsistencyRequired: brandConsistencyRequired,
        pillsRemaining: pillsRemaining,
        packSize: packSize,
        refillThresholdDays: refillThresholdDays,
        estimatedPackCostEgp: estimatedPackCostEgp,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Updates a regimen (partial PATCH) and refreshes the stack.
  Future<bool> updateRegimen(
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
    try {
      final repository = await _repository();
      await repository.updateRegimen(
        regimenId,
        name: name,
        regimenType: regimenType,
        activeIngredients: activeIngredients,
        dosageAmount: dosageAmount,
        dosageUnit: dosageUnit,
        timingAnchor: timingAnchor,
        foodRule: foodRule,
        fastedBufferMin: fastedBufferMin,
        pillsRemaining: pillsRemaining,
        packSize: packSize,
        refillThresholdDays: refillThresholdDays,
        estimatedPackCostEgp: estimatedPackCostEgp,
        active: active,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Adds a lab result row and refreshes the trend cards.
  Future<bool> addLabResult({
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
    try {
      final repository = await _repository();
      await repository.createLabResult(
        biomarkerKey: biomarkerKey,
        panelName: panelName,
        value: value,
        unit: unit,
        refLow: refLow,
        refHigh: refHigh,
        testedAt: testedAt,
        nextDueDate: nextDueDate,
        notes: notes,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// True when the last [take]/[skip] was queued locally while offline.
  bool lastDoseQueuedOffline = false;

  /// Skips one slot's dose with its deterministic idempotency key.
  Future<bool> skip(RegimenSlotView slot) =>
      _logDose(slot, skipped: true);

  Future<bool> _logDose(
    RegimenSlotView slot, {
    bool skipped = false,
  }) async {
    final current = state.value;
    if (current is RegimenStackData &&
        current.pendingRegimenIds.contains(slot.regimenId)) {
      return false;
    }
    lastDoseQueuedOffline = false;
    if (current is RegimenStackData) {
      state = AsyncData(
        current.copyWith(
          pendingRegimenIds: {...current.pendingRegimenIds, slot.regimenId},
        ),
      );
    }
    try {
      final repository = await _repository();
      final outcome = await repository.logDose(
        slot,
        takenAt: DateTime.now(),
        skipped: skipped,
      );
      lastDoseQueuedOffline = outcome.offlineQueued;
      _recordOutcomes([outcome]);
      await refresh();
      await _syncBufferActivity();
      return true;
    } on Object {
      final latest = state.value;
      if (latest is RegimenStackData &&
          latest.pendingRegimenIds.contains(slot.regimenId)) {
        state = AsyncData(
          latest.copyWith(
            pendingRegimenIds: {...latest.pendingRegimenIds}
              ..remove(slot.regimenId),
          ),
        );
      }
      return false;
    }
  }

  /// Undoes a logged or skipped dose using its server log id.
  Future<bool> undoDose(RegimenSlotView slot) async {
    final logId = slot.logId;
    if (logId == null || logId.isEmpty) return false;
    try {
      final repository = await _repository();
      await repository.undoDose(regimenId: slot.regimenId, logId: logId);
      _authoritativeSafeAt.remove(slot.regimenId);
      _refillDueIds.remove(slot.regimenId);
      await refresh();
      await _syncBufferActivity();
      return true;
    } on Object {
      return false;
    }
  }

  /// Deletes a regimen and refreshes the stack.
  Future<bool> deleteRegimen(String regimenId) async {
    try {
      final repository = await _repository();
      await repository.deleteRegimen(regimenId);
      _authoritativeSafeAt.remove(regimenId);
      _refillDueIds.remove(regimenId);
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Pauses a regimen (keeps history, hides it from the daily stack).
  Future<bool> pauseRegimen(String regimenId) =>
      updateRegimen(regimenId, active: false);

  /// Resumes a paused regimen.
  Future<bool> resumeRegimen(String regimenId) =>
      updateRegimen(regimenId, active: true);

  /// Edits a lab result row and refreshes the trend cards.
  Future<bool> updateLabResult(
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
    try {
      final repository = await _repository();
      await repository.updateLabResult(
        labId,
        biomarkerKey: biomarkerKey,
        panelName: panelName,
        value: value,
        unit: unit,
        refLow: refLow,
        refHigh: refHigh,
        testedAt: testedAt,
        nextDueDate: nextDueDate,
        notes: notes,
      );
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Deletes a lab result row and refreshes the trend cards.
  Future<bool> deleteLabResult(String labId) async {
    try {
      final repository = await _repository();
      await repository.deleteLabResult(labId);
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }
}
