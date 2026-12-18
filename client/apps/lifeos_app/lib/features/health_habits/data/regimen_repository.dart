/// Regimen & Labs repository: online day stack + labs with encrypted offline
/// cache fallback, deterministic take-all fan-out, one-tap Auto-Space anchor
/// PATCHes, restock, and the Doctor Summary export (TASK-304B plan D4, D5,
/// D11, D12).
library;

import 'dart:convert';

import 'package:lifeos_app/features/health_habits/data/health_cache_store.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_gateway.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_idempotency.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'regimen_repository.g.dart';

/// A day stack plus its regimen rows, logs join, and offline flag.
class RegimenStackSnapshot {
  /// Creates a snapshot.
  const RegimenStackSnapshot({
    required this.stack,
    required this.regimens,
    required this.offline,
  });

  /// The deterministic day stack.
  final DayStackView stack;

  /// Active regimen rows (stock metadata: threshold, pack size, pack cost).
  final List<RegimenView> regimens;

  /// True when the snapshot was served from the encrypted cache.
  final bool offline;
}

/// Lab results plus their offline flag.
class RegimenLabSnapshot {
  /// Creates a lab snapshot.
  const RegimenLabSnapshot({required this.results, required this.offline});

  /// Flat lab rows for every biomarker.
  final List<LabResultView> results;

  /// True when the rows were served from the encrypted cache.
  final bool offline;
}

/// The Regimen & Labs repository contract consumed by the feature
/// controllers.
abstract interface class RegimenRepository {
  /// Loads the day stack: online first, then the encrypted cache when offline.
  ///
  /// Throws a transport failure when neither the network nor a cache is
  /// available (the Error face).
  Future<RegimenStackSnapshot> loadStack({String? date});

  /// Logs one dose with a deterministic idempotency key derived from
  /// `(regimenId, scheduledFor)` (plan D4). With [skipped] the log is sent as
  /// an explicit `skipped` action instead of `taken`. Offline failures are
  /// queued and flushed on the next successful [loadStack].
  Future<RegimenLogOutcome> logDose(
    RegimenSlotView slot, {
    required DateTime takenAt,
    bool skipped = false,
  });

  /// Undoes a logged/skipped dose by deleting its log row.
  Future<void> undoDose({required String regimenId, required String logId});

  /// Deletes (soft-deletes) a regimen.
  Future<void> deleteRegimen(String regimenId);

  /// "Take All in Slot": fans out one idempotent dose log per pending slot in
  /// [group], returning every per-dose outcome (refill flags, ripple shifts,
  /// authoritative safe coffee/meal instants).
  Future<List<RegimenLogOutcome>> takeAllInSlot(
    SlotGroupView group, {
    required DateTime takenAt,
  });

  /// One-tap "Auto-Space Safely": PATCHes each proposal's `timing_anchor`
  /// onto its regimen and returns the updated rows (plan D5).
  Future<List<RegimenView>> autoSpaceSafely(List<StackProposalView> proposals);

  /// Restocks a regimen by [pillsAdded] pills.
  Future<RegimenView> restock({
    required String regimenId,
    required int pillsAdded,
  });

  /// Creates a regimen.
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
  });

  /// Updates a regimen (partial PATCH).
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
  });

  /// Loads lab rows: online first, then the encrypted cache when offline.
  Future<RegimenLabSnapshot> loadLabs();

  /// Creates a lab result row.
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
  });

  /// Updates a lab result row (partial PATCH; empty strings clear fields).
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
  });

  /// Deletes a lab result row.
  Future<void> deleteLabResult(String labId);

  /// Loads the server Doctor Summary export (online, cached fallback) in the
  /// requested language (`en` / `ar`).
  Future<LabSummaryView> loadSummary({String language = 'en'});
}

/// Default repository implementation.
class CachedRegimenRepository implements RegimenRepository {
  /// Creates the repository.
  const CachedRegimenRepository({required this.gateway, required this.cache});

  /// Regimen/lab API gateway.
  final RegimenGateway gateway;

  /// Encrypted offline cache port.
  final HealthCache cache;

  static const _stackKey = 'regimens.stack';
  static const _regimensKey = 'regimens.list';
  static const _labsKey = 'regimens.labs';
  static const _summaryKey = 'regimens.summary';
  static const _queueKey = 'regimens.queue';

  String _summaryKeyFor(String language) => '$_summaryKey.$language';

  @override
  Future<RegimenStackSnapshot> loadStack({String? date}) async {
    await _flushQueue();
    try {
      final results = await Future.wait<Object>([
        gateway.dayStack(date: date),
        gateway.logs(date: date),
        gateway.listRegimens(active: true),
      ]);
      final base = results[0] as DayStackView;
      final logs = results[1] as List<RegimenLogView>;
      final regimens = results[2] as List<RegimenView>;
      final stack = base.joinLogs(logs);
      await cache.write(_stackKey, jsonEncode(stack.toJson()));
      await cache.write(
        _regimensKey,
        jsonEncode([for (final regimen in regimens) _regimenToJson(regimen)]),
      );
      return RegimenStackSnapshot(
        stack: stack,
        regimens: List.unmodifiable(regimens),
        offline: false,
      );
    } on Object {
      // Any gateway failure falls back to the encrypted cache; when nothing
      // is cached the original failure surfaces as the calm Error face.
      final cached = await _readCachedStack();
      if (cached != null) {
        return RegimenStackSnapshot(
          stack: cached,
          regimens: await _readCachedRegimens(),
          offline: true,
        );
      }
      rethrow;
    }
  }

  @override
  Future<RegimenLogOutcome> logDose(
    RegimenSlotView slot, {
    required DateTime takenAt,
    bool skipped = false,
  }) async {
    // Anchor-less slots (`fixed_time`/unscheduled) come back with
    // `scheduled_for: null`; seeding from the tap instant would change the
    // idempotency key on every tap and allow double-logging. Use a stable
    // per-local-civil-day seed instead (Doc 07 §6.7-59).
    final scheduledFor =
        slot.scheduledFor?.toUtc().toIso8601String() ??
        localDaySeedIso(takenAt);
    final clientEventId = regimenDoseEventId(
      regimenId: slot.regimenId,
      scheduledForIso: scheduledFor,
    );
    final action = skipped ? 'skipped' : 'taken';
    final takenAtIso = skipped ? null : takenAt.toUtc().toIso8601String();
    try {
      return await gateway.logDose(
        regimenId: slot.regimenId,
        clientEventId: clientEventId,
        action: action,
        scheduledFor: scheduledFor,
        takenAt: takenAtIso,
      );
    } on HealthFailure catch (failure) {
      if (failure.kind != HealthFailureKind.offline) rethrow;
      await _enqueue({
        'kind': 'log',
        'regimenId': slot.regimenId,
        'clientEventId': clientEventId,
        'action': action,
        'scheduledFor': scheduledFor,
        'takenAt': takenAtIso,
        'fasted': !skipped && slot.isFasted,
        'fasted_buffer_min': slot.fastedBufferMin,
      });
      return RegimenLogOutcome(
        regimenId: slot.regimenId,
        persisted: false,
        status: skipped ? DoseStatus.skipped : DoseStatus.taken,
        refillDue: false,
        refillThresholdDays: 0,
        takenAt: skipped ? null : takenAt,
        safeCoffeeMealAt: !skipped && slot.isFasted
            ? takenAt.add(Duration(minutes: slot.fastedBufferMin ?? 30))
            : null,
        offlineQueued: true,
      );
    }
  }

  @override
  Future<void> undoDose({
    required String regimenId,
    required String logId,
  }) async {
    try {
      await gateway.deleteDoseLog(regimenId: regimenId, logId: logId);
    } on HealthFailure catch (failure) {
      if (failure.kind != HealthFailureKind.offline) rethrow;
      await _enqueue({
        'kind': 'undo',
        'regimenId': regimenId,
        'logId': logId,
      });
    }
  }

  @override
  Future<void> deleteRegimen(String regimenId) =>
      gateway.deleteRegimen(regimenId);

  Future<List<Map<String, Object?>>> _readQueue() async {
    final raw = await cache.read(_queueKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) item.cast<String, Object?>(),
      ];
    } on FormatException {
      return const [];
    }
  }

  Future<void> _enqueue(Map<String, Object?> entry) async {
    final queue = [...await _readQueue(), entry];
    await cache.write(_queueKey, jsonEncode(queue));
  }

  Future<void> _flushQueue() async {
    final queue = await _readQueue();
    if (queue.isEmpty) return;
    final remaining = <Map<String, Object?>>[];
    for (final entry in queue) {
      try {
        final kind = entry['kind'] as String?;
        if (kind == 'log') {
          await gateway.logDose(
            regimenId: entry['regimenId']! as String,
            clientEventId: entry['clientEventId']! as String,
            action: entry['action'] as String? ?? 'taken',
            scheduledFor: entry['scheduledFor']! as String,
            takenAt: entry['takenAt'] as String?,
          );
        } else if (kind == 'undo') {
          await gateway.deleteDoseLog(
            regimenId: entry['regimenId']! as String,
            logId: entry['logId']! as String,
          );
        }
      } on Object {
        remaining.add(entry);
      }
    }
    await cache.write(_queueKey, jsonEncode(remaining));
  }

  @override
  Future<List<RegimenLogOutcome>> takeAllInSlot(
    SlotGroupView group, {
    required DateTime takenAt,
  }) async {
    final outcomes = <RegimenLogOutcome>[];
    for (final slot in group.slots) {
      if (!slot.canTake) continue;
      outcomes.add(await logDose(slot, takenAt: takenAt));
    }
    return outcomes;
  }

  @override
  Future<List<RegimenView>> autoSpaceSafely(
    List<StackProposalView> proposals,
  ) async {
    final updated = <RegimenView>[];
    for (final proposal in proposals) {
      updated.add(
        await gateway.applyTimingAnchor(
          regimenId: proposal.regimenId,
          proposedAnchor: proposal.proposedAnchor,
        ),
      );
    }
    return updated;
  }

  @override
  Future<RegimenView> restock({
    required String regimenId,
    required int pillsAdded,
  }) => gateway.restock(regimenId: regimenId, pillsAdded: pillsAdded);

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
  }) => gateway.createRegimen(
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
  }) => gateway.updateRegimen(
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

  @override
  Future<RegimenLabSnapshot> loadLabs() async {
    try {
      final results = await gateway.listLabs();
      await cache.write(
        _labsKey,
        jsonEncode([for (final row in results) row.toJson()]),
      );
      return RegimenLabSnapshot(results: results, offline: false);
    } on Object {
      final cached = await _readCachedLabs();
      if (cached != null) {
        return RegimenLabSnapshot(results: cached, offline: true);
      }
      rethrow;
    }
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
    final created = await gateway.createLabResult(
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
    await _invalidateSummaryCache();
    return created;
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
    final updated = await gateway.updateLabResult(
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
    final cached = await _readCachedLabs();
    if (cached != null) {
      await cache.write(
        _labsKey,
        jsonEncode([
          for (final row in cached)
            if (row.id == updated.id) updated else row,
        ]),
      );
    }
    await _invalidateSummaryCache();
    return updated;
  }

  @override
  Future<void> deleteLabResult(String labId) async {
    await gateway.deleteLabResult(labId);
    final cached = await _readCachedLabs();
    if (cached != null) {
      await cache.write(
        _labsKey,
        jsonEncode([
          for (final row in cached)
            if (row.id != labId) row,
        ]),
      );
    }
    await _invalidateSummaryCache();
  }

  Future<void> _invalidateSummaryCache() async {
    await cache.write(_summaryKey, '');
    await cache.write(_summaryKeyFor('en'), '');
    await cache.write(_summaryKeyFor('ar'), '');
  }

  @override
  Future<LabSummaryView> loadSummary({String language = 'en'}) async {
    final lang = language == 'ar' ? 'ar' : 'en';
    try {
      final summary = await gateway.labSummary(language: lang);
      await cache.write(_summaryKeyFor(lang), jsonEncode(summary.toJson()));
      return summary;
    } on Object {
      final raw =
          await cache.read(_summaryKeyFor(lang)) ??
          await cache.read(_summaryKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            return LabSummaryView.fromJson(decoded.cast<String, Object?>());
          }
        } on FormatException {
          // Fall through and rethrow the transport failure.
        }
      }
      rethrow;
    }
  }

  Future<DayStackView?> _readCachedStack() async {
    final raw = await cache.read(_stackKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return DayStackView.fromJson(decoded.cast<String, Object?>());
    } on FormatException {
      return null;
    }
  }

  Future<List<RegimenView>> _readCachedRegimens() async {
    final raw = await cache.read(_regimensKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) _regimenFromJson(item.cast<String, Object?>()),
      ];
    } on FormatException {
      return const [];
    }
  }

  Map<String, Object?> _regimenToJson(RegimenView regimen) => {
    'id': regimen.id,
    'name': regimen.name,
    'regimen_type': regimen.regimenType,
    'active': regimen.active,
    'brand_consistency_required': regimen.brandConsistencyRequired,
    'active_ingredients': regimen.activeIngredients,
    'dosage_amount': regimen.dosageAmount,
    'dosage_unit': regimen.dosageUnit,
    'timing_anchor': regimen.timingAnchor,
    'food_rule': regimen.foodRule,
    'fasted_buffer_min': regimen.fastedBufferMin,
    'pills_remaining': regimen.pillsRemaining,
    'pack_size': regimen.packSize,
    'refill_threshold_days': regimen.refillThresholdDays,
    'estimated_pack_cost_egp': regimen.estimatedPackCostEgp,
  };

  RegimenView _regimenFromJson(Map<String, Object?> json) => RegimenView(
    id: json['id']! as String,
    name: json['name']! as String,
    regimenType: json['regimen_type']! as String,
    active: json['active'] != false,
    brandConsistencyRequired: json['brand_consistency_required'] == true,
    activeIngredients: [
      for (final tag in (json['active_ingredients'] as List?) ?? const [])
        tag.toString(),
    ],
    dosageAmount: json['dosage_amount'] as String?,
    dosageUnit: json['dosage_unit'] as String?,
    timingAnchor: json['timing_anchor'] as String?,
    foodRule: json['food_rule'] as String?,
    fastedBufferMin: (json['fasted_buffer_min'] as num?)?.toInt(),
    pillsRemaining: (json['pills_remaining'] as num?)?.toInt(),
    packSize: (json['pack_size'] as num?)?.toInt(),
    refillThresholdDays: (json['refill_threshold_days'] as num?)?.toInt(),
    estimatedPackCostEgp: json['estimated_pack_cost_egp'] as String?,
  );

  Future<List<LabResultView>?> _readCachedLabs() async {
    final raw = await cache.read(_labsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return [
        for (final item in decoded)
          if (item is Map) LabResultView.fromJson(item.cast<String, Object?>()),
      ];
    } on FormatException {
      return null;
    }
  }
}

/// Application-wide regimen repository.
@Riverpod(keepAlive: true)
Future<RegimenRepository> regimenRepository(Ref ref) async {
  final cache = await ref.watch(healthCacheStoreProvider.future);
  return CachedRegimenRepository(
    gateway: ref.watch(regimenGatewayProvider),
    cache: cache,
  );
}
