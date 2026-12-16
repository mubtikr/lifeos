/// Health & Habits repository: online snapshot with offline cache fallback,
/// readiness seam (manual zero-hardware mode today), on-device trend series,
/// and write-through habit/condition mutations (TASK-303B plan D2–D4, D6–D9).
library;

import 'dart:convert';
import 'dart:isolate';

import 'package:lifeos_app/features/health_habits/data/biometric_health_host.dart';
import 'package:lifeos_app/features/health_habits/data/health_cache_store.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'health_habits_repository.g.dart';

/// A health snapshot, online or served from the encrypted cache.
class HealthSnapshot {
  /// Creates a snapshot.
  const HealthSnapshot({
    required this.habits,
    required this.conditions,
    required this.contraindications,
    required this.offline,
  });

  /// Habits (building, incubator and maintenance).
  final List<HabitCard> habits;

  /// Medical condition cards.
  final List<ConditionCard> conditions;

  /// Currently active contraindications.
  final List<ContraindicationCard> contraindications;

  /// True when the snapshot came from the Offline/Cached face.
  final bool offline;
}

/// The Health & Habits repository contract consumed by the feature
/// controllers.
abstract interface class HealthHabitsRepository {
  /// Loads the snapshot: online first, then the encrypted cache when offline.
  ///
  /// Throws [HealthFailure] when neither the network nor a cache is
  /// available (the Error face).
  Future<HealthSnapshot> loadSnapshot();

  /// The readiness seam — [ManualReadiness] from the local subjective
  /// check-in today, or null before the first rating (plan D3).
  Future<ReadinessState?> readiness();

  /// Persists the manual subjective energy rating (1–5) and optional sleep
  /// hours locally (Doc 03 §3.2-7 zero-hardware mode).
  Future<ManualReadiness> saveSubjective({
    required int subjective,
    double? sleepHours,
  });

  /// Loads on-device HealthKit samples since [sinceIso] into sleep/HRV
  /// series (plan D4).
  Future<HealthTrends?> loadTrends({required String sinceIso});

  /// Whether the host currently holds HealthKit read permission.
  Future<bool> requestHealthPermissions();

  /// Last recorded HealthKit authorization verdict (null = never asked).
  Future<bool?> wearablePermission();

  /// Persists the HealthKit authorization verdict locally so rebuilds keep
  /// showing the connected face instead of reverting to "needs access".
  Future<void> saveWearablePermission(bool granted);

  /// Creates a habit (backend routes it to seed or incubator).
  Future<HabitCard> createHabit({
    required String title,
    required String pillarId,
    required String anchorEvent,
    required String seedAction,
    required String targetAction,
  });

  /// Logs a habit check-in for [date] with a deterministic idempotency key.
  Future<HabitCard> logHabit({
    required String habitId,
    required String date,
    required String status,
    required String clientEventId,
  });

  /// Activates an incubated habit; may return the unchanged incubator
  /// snapshot when no slot is free.
  Future<HabitCard> activateHabit(String habitId);

  /// Creates a condition.
  Future<ConditionCard> createCondition({
    required String conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  });

  /// Updates a condition.
  Future<ConditionCard> updateCondition(
    String conditionId, {
    String? conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  });

  /// Deletes a condition.
  Future<void> deleteCondition(String conditionId);

  /// Lists life pillar options for the Add Habit sheet.
  Future<List<PillarOption>> listPillars();
}

/// Default repository implementation.
class CachedHealthHabitsRepository implements HealthHabitsRepository {
  /// Creates the repository.
  CachedHealthHabitsRepository({
    required this.gateway,
    required this.cache,
    required this.host,
  });

  /// Health API gateway.
  final HealthHabitsGateway gateway;

  /// Encrypted offline cache port.
  final HealthCache cache;

  /// Native biometric host seam.
  final BiometricHealthHost host;

  static const _habitsKey = 'habits';
  static const _conditionsKey = 'conditions';
  static const _contraindicationsKey = 'contraindications';
  static const _subjectiveKey = 'readiness.subjective';
  static const _wearablePermissionKey = 'wearable.permission';

  @override
  Future<HealthSnapshot> loadSnapshot() async {
    try {
      final results = await Future.wait<Object>([
        gateway.listHabits(),
        gateway.listConditions(),
        gateway.contraindications(),
      ]);
      final habits = results[0] as List<HabitCard>;
      final conditions = results[1] as List<ConditionCard>;
      final contraindications = results[2] as List<ContraindicationCard>;
      await _writeCache(
        habits: habits,
        conditions: conditions,
        contraindications: contraindications,
      );
      return HealthSnapshot(
        habits: List.unmodifiable(habits),
        conditions: List.unmodifiable(conditions),
        contraindications: List.unmodifiable(contraindications),
        offline: false,
      );
    } on HealthFailure {
      return _cachedSnapshot();
    }
  }

  Future<HealthSnapshot> _cachedSnapshot() async {
    final habits = await _readHabits();
    final conditions = await _readConditions();
    final contraindications = await _readContraindications();
    if (habits.isEmpty && conditions.isEmpty && contraindications.isEmpty) {
      throw const HealthFailure('no network and no cached health snapshot');
    }
    return HealthSnapshot(
      habits: List.unmodifiable(habits),
      conditions: List.unmodifiable(conditions),
      contraindications: List.unmodifiable(contraindications),
      offline: true,
    );
  }

  @override
  Future<ReadinessState?> readiness() async {
    final raw = await cache.read(_subjectiveKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return ManualReadiness.fromJson(decoded.cast<String, Object?>());
    } on FormatException {
      return null;
    }
  }

  @override
  Future<ManualReadiness> saveSubjective({
    required int subjective,
    double? sleepHours,
  }) async {
    final state = ManualReadiness(
      subjective: subjective.clamp(1, 5),
      manualSleepHours: sleepHours,
    );
    await cache.write(_subjectiveKey, jsonEncode(state.toJson()));
    return state;
  }

  @override
  Future<HealthTrends?> loadTrends({required String sinceIso}) async {
    try {
      final samples = await host.fetchRecentSamples(sinceIso);
      if (samples.isEmpty) return null;
      // Large batches are mapped off the UI isolate (Doc 01 §8-2,
      // Doc 06 §3.3-19); small 7-day windows map inline without spawning an
      // isolate for a handful of points.
      if (samples.length > 32) {
        return await Isolate.run(() => mapSamplesToTrends(samples));
      }
      return mapSamplesToTrends(samples);
    } on Object catch (error) {
      throw HealthFailure('trends failed: $error');
    }
  }

  @override
  Future<bool> requestHealthPermissions() async {
    try {
      return await host.requestPermissions();
    } on Object catch (error) {
      throw HealthFailure('permission request failed: $error');
    }
  }

  @override
  Future<bool?> wearablePermission() async {
    final raw = await cache.read(_wearablePermissionKey);
    if (raw == 'true') return true;
    if (raw == 'false') return false;
    return null;
  }

  @override
  Future<void> saveWearablePermission(bool granted) =>
      cache.write(_wearablePermissionKey, granted ? 'true' : 'false');

  @override
  Future<HabitCard> createHabit({
    required String title,
    required String pillarId,
    required String anchorEvent,
    required String seedAction,
    required String targetAction,
  }) async {
    final created = await gateway.createHabit(
      title: title,
      pillarId: pillarId,
      anchorEvent: anchorEvent,
      seedAction: seedAction,
      targetAction: targetAction,
    );
    final habits = await _readHabits();
    await _writeHabits([created, ...habits.where((h) => h.id != created.id)]);
    return created;
  }

  @override
  Future<HabitCard> logHabit({
    required String habitId,
    required String date,
    required String status,
    required String clientEventId,
  }) async {
    final updated = await gateway.logHabit(
      habitId: habitId,
      date: date,
      status: status,
      clientEventId: clientEventId,
    );
    final habits = await _readHabits();
    await _writeHabits([
      for (final habit in habits)
        if (habit.id == updated.id) updated else habit,
    ]);
    return updated;
  }

  @override
  Future<HabitCard> activateHabit(String habitId) async {
    final updated = await gateway.activateHabit(habitId);
    final habits = await _readHabits();
    await _writeHabits([
      for (final habit in habits)
        if (habit.id == updated.id) updated else habit,
    ]);
    return updated;
  }

  @override
  Future<ConditionCard> createCondition({
    required String conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  }) async {
    final created = await gateway.createCondition(
      conditionName: conditionName,
      category: category,
      severity: severity,
      safetyConstraints: safetyConstraints,
      active: active,
    );
    final conditions = await _readConditions();
    await _writeConditions([created, ...conditions]);
    final rules = await gateway.contraindications();
    await _writeContraindications(rules);
    return created;
  }

  @override
  Future<ConditionCard> updateCondition(
    String conditionId, {
    String? conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  }) async {
    final updated = await gateway.updateCondition(
      conditionId,
      conditionName: conditionName,
      category: category,
      severity: severity,
      safetyConstraints: safetyConstraints,
      active: active,
    );
    final conditions = await _readConditions();
    await _writeConditions([
      for (final condition in conditions)
        if (condition.id == updated.id) updated else condition,
    ]);
    final rules = await gateway.contraindications();
    await _writeContraindications(rules);
    return updated;
  }

  @override
  Future<void> deleteCondition(String conditionId) async {
    await gateway.deleteCondition(conditionId);
    final conditions = await _readConditions();
    await _writeConditions([
      for (final condition in conditions)
        if (condition.id != conditionId) condition,
    ]);
    final rules = await gateway.contraindications();
    await _writeContraindications(rules);
  }

  @override
  Future<List<PillarOption>> listPillars() => gateway.listPillars();

  Future<void> _writeCache({
    required List<HabitCard> habits,
    required List<ConditionCard> conditions,
    required List<ContraindicationCard> contraindications,
  }) async {
    await _writeHabits(habits);
    await _writeConditions(conditions);
    await _writeContraindications(contraindications);
  }

  Future<void> _writeHabits(List<HabitCard> habits) => cache.write(
    _habitsKey,
    jsonEncode([for (final habit in habits) habit.toJson()]),
  );

  Future<void> _writeConditions(List<ConditionCard> conditions) => cache.write(
    _conditionsKey,
    jsonEncode([for (final condition in conditions) condition.toJson()]),
  );

  Future<void> _writeContraindications(List<ContraindicationCard> rules) =>
      cache.write(
        _contraindicationsKey,
        jsonEncode([for (final rule in rules) rule.toJson()]),
      );

  Future<List<HabitCard>> _readHabits() async {
    final raw = await cache.read(_habitsKey);
    return _decodeList(raw, HabitCard.fromJson);
  }

  Future<List<ConditionCard>> _readConditions() async {
    final raw = await cache.read(_conditionsKey);
    return _decodeList(raw, ConditionCard.fromJson);
  }

  Future<List<ContraindicationCard>> _readContraindications() async {
    final raw = await cache.read(_contraindicationsKey);
    return _decodeList(raw, ContraindicationCard.fromJson);
  }

  List<T> _decodeList<T>(String? raw, T? Function(Map<String, Object?>) map) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final result = <T>[];
      for (final item in decoded) {
        if (item is Map) {
          final mapped = map(item.cast<String, Object?>());
          if (mapped != null) result.add(mapped);
        }
      }
      return result;
    } on FormatException {
      return const [];
    }
  }
}

/// Application-wide health repository.
@Riverpod(keepAlive: true)
Future<HealthHabitsRepository> healthHabitsRepository(Ref ref) async {
  final cache = await ref.watch(healthCacheStoreProvider.future);
  return CachedHealthHabitsRepository(
    gateway: ref.watch(healthHabitsGatewayProvider),
    cache: cache,
    host: ref.watch(biometricHealthHostProvider),
  );
}
