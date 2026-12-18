/// Health & Habits Deep View state (TASK-303B plan D3, D12; T-W3-01).
///
/// Sealed states keep all five mandatory faces explicit (Doc 01 §8-9).
library;

import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_capacity.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/health_platform_support.dart';
import 'package:lifeos_app/features/health_habits/domain/health_today.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'health_habits_controller.g.dart';

/// One of the deep view's five mandated faces.
sealed class HealthHabitsState {
  const HealthHabitsState();
}

/// Calm obsidian shimmer skeletons matching the real card geometry.
final class HealthHabitsLoading extends HealthHabitsState {
  /// Creates the loading face.
  const HealthHabitsLoading();
}

/// No health baseline exists yet — purposeful guidance plus one CTA.
final class HealthHabitsEmpty extends HealthHabitsState {
  /// Creates the empty face.
  const HealthHabitsEmpty();
}

/// Nothing could be loaded and nothing was cached.
final class HealthHabitsError extends HealthHabitsState {
  /// Creates the error face.
  const HealthHabitsError();
}

/// Shared data fields for the populated and offline faces.
sealed class HealthHabitsData extends HealthHabitsState {
  /// Creates the data face.
  const HealthHabitsData({
    required this.habits,
    required this.conditions,
    required this.contraindications,
    required this.readiness,
    required this.trends,
    required this.usesHealthKit,
    required this.wearablePermissionGranted,
    this.activationRefused = false,
    this.todayAggregate,
    this.conditionSchema,
    this.wearableStatus,
    this.ingestToken,
  });

  /// All habits (building, incubator, maintenance).
  final List<HabitCard> habits;

  /// Medical condition cards.
  final List<ConditionCard> conditions;

  /// Currently active contraindications.
  final List<ContraindicationCard> contraindications;

  /// Readiness state, or null before the first subjective rating (plan D3).
  final ReadinessState? readiness;

  /// On-device HealthKit (or server fallback) trend series.
  final HealthTrends? trends;

  /// Whether the running platform has the iOS HealthKit bridge host.
  final bool usesHealthKit;

  /// HealthKit authorization verdict: null = not asked yet this session.
  final bool? wearablePermissionGranted;

  /// True after an incubation activation was refused for a busy slot (D8).
  final bool activationRefused;

  /// Aggregate "today" snapshot (`GET /health/today`), when the backend
  /// provides it.
  final HealthTodayAggregate? todayAggregate;

  /// Condition editor schema (`GET /health/conditions/schema`), when present.
  final ConditionSchema? conditionSchema;

  /// Real wearable status (`GET /health/wearables/status`), when present.
  final WearableStatusView? wearableStatus;

  /// Ephemeral newly-created ingest token (shown once, never cached).
  final WearableIngestToken? ingestToken;

  /// Compact regimen summary for the Today strip.
  RegimenTodaySummary? get regimenToday => todayAggregate?.regimen;

  /// Habits occupying a building slot (seed/sprout/rooted).
  List<HabitCard> get buildingHabits => [
    for (final habit in habits)
      if (habit.stage.isBuilding) habit,
  ];

  /// Habits already in maintenance (slot freed).
  List<HabitCard> get maintenanceHabits => [
    for (final habit in habits)
      if (habit.stage.isMaintenance) habit,
  ];

  /// Habits waiting in the incubator queue.
  List<HabitCard> get incubatorHabits => [
    for (final habit in habits)
      if (habit.stage == HabitStage.incubator) habit,
  ];

  /// Active (non-paused, non-archived) habits eligible for today's checklist.
  List<HabitCard> get todayHabits => [
    for (final habit in habits)
      if (habit.active &&
          habit.stage != HabitStage.incubator &&
          !habit.isArchived)
        habit,
  ];

  /// Capacity Cap view (building count vs. the mirrored backend cap).
  CapacityView get capacity => CapacityView.fromHabits(habits);

  /// Returns a copy with selected fields replaced.
  HealthHabitsData copyWith({
    List<HabitCard>? habits,
    List<ConditionCard>? conditions,
    List<ContraindicationCard>? contraindications,
    ReadinessState? readiness,
    HealthTrends? trends,
    bool clearReadiness = false,
    bool clearTrends = false,
    bool? wearablePermissionGranted,
    bool? activationRefused,
    HealthTodayAggregate? todayAggregate,
    bool clearTodayAggregate = false,
    ConditionSchema? conditionSchema,
    WearableStatusView? wearableStatus,
    WearableIngestToken? ingestToken,
    bool clearIngestToken = false,
  });
}

/// The designed, online state.
final class HealthHabitsPopulated extends HealthHabitsData {
  /// Creates the populated face.
  const HealthHabitsPopulated({
    required super.habits,
    required super.conditions,
    required super.contraindications,
    required super.readiness,
    required super.trends,
    required super.usesHealthKit,
    required super.wearablePermissionGranted,
    super.activationRefused,
    super.todayAggregate,
    super.conditionSchema,
    super.wearableStatus,
    super.ingestToken,
  });

  @override
  HealthHabitsPopulated copyWith({
    List<HabitCard>? habits,
    List<ConditionCard>? conditions,
    List<ContraindicationCard>? contraindications,
    ReadinessState? readiness,
    HealthTrends? trends,
    bool clearReadiness = false,
    bool clearTrends = false,
    bool? wearablePermissionGranted,
    bool? activationRefused,
    HealthTodayAggregate? todayAggregate,
    bool clearTodayAggregate = false,
    ConditionSchema? conditionSchema,
    WearableStatusView? wearableStatus,
    WearableIngestToken? ingestToken,
    bool clearIngestToken = false,
  }) => HealthHabitsPopulated(
    habits: habits ?? this.habits,
    conditions: conditions ?? this.conditions,
    contraindications: contraindications ?? this.contraindications,
    readiness: clearReadiness ? null : (readiness ?? this.readiness),
    trends: clearTrends ? null : (trends ?? this.trends),
    usesHealthKit: usesHealthKit,
    wearablePermissionGranted:
        wearablePermissionGranted ?? this.wearablePermissionGranted,
    activationRefused: activationRefused ?? this.activationRefused,
    todayAggregate: clearTodayAggregate
        ? null
        : (todayAggregate ?? this.todayAggregate),
    conditionSchema: conditionSchema ?? this.conditionSchema,
    wearableStatus: wearableStatus ?? this.wearableStatus,
    ingestToken: clearIngestToken ? null : (ingestToken ?? this.ingestToken),
  );
}

/// Cached data is serving while the network is unavailable.
final class HealthHabitsOffline extends HealthHabitsData {
  /// Creates the offline face.
  const HealthHabitsOffline({
    required super.habits,
    required super.conditions,
    required super.contraindications,
    required super.readiness,
    required super.trends,
    required super.usesHealthKit,
    required super.wearablePermissionGranted,
    super.activationRefused,
    super.todayAggregate,
    super.conditionSchema,
    super.wearableStatus,
    super.ingestToken,
  });

  @override
  HealthHabitsOffline copyWith({
    List<HabitCard>? habits,
    List<ConditionCard>? conditions,
    List<ContraindicationCard>? contraindications,
    ReadinessState? readiness,
    HealthTrends? trends,
    bool clearReadiness = false,
    bool clearTrends = false,
    bool? wearablePermissionGranted,
    bool? activationRefused,
    HealthTodayAggregate? todayAggregate,
    bool clearTodayAggregate = false,
    ConditionSchema? conditionSchema,
    WearableStatusView? wearableStatus,
    WearableIngestToken? ingestToken,
    bool clearIngestToken = false,
  }) => HealthHabitsOffline(
    habits: habits ?? this.habits,
    conditions: conditions ?? this.conditions,
    contraindications: contraindications ?? this.contraindications,
    readiness: clearReadiness ? null : (readiness ?? this.readiness),
    trends: clearTrends ? null : (trends ?? this.trends),
    usesHealthKit: usesHealthKit,
    wearablePermissionGranted:
        wearablePermissionGranted ?? this.wearablePermissionGranted,
    activationRefused: activationRefused ?? this.activationRefused,
    todayAggregate: clearTodayAggregate
        ? null
        : (todayAggregate ?? this.todayAggregate),
    conditionSchema: conditionSchema ?? this.conditionSchema,
    wearableStatus: wearableStatus ?? this.wearableStatus,
    ingestToken: clearIngestToken ? null : (ingestToken ?? this.ingestToken),
  );
}

/// Loads and mutates the Health & Habits Deep View.
@Riverpod(keepAlive: true)
class HealthHabitsController extends _$HealthHabitsController {
  /// Stage of the most recently created habit (for the confirmation snack).
  HabitStage? lastAddedStage;

  @override
  Future<HealthHabitsState> build() async {
    final repository = await ref.watch(healthHabitsRepositoryProvider.future);
    final support = HealthPlatformSupport.resolve(
      ref.watch(platformCapabilitiesProvider),
    );
    final today = todayLocalDate(DateTime.now());
    try {
      final snapshot = await repository.loadSnapshot(asOf: today);
      final readiness = await repository.readiness(date: today);
      final permission = await repository.wearablePermission();
      ConditionSchema? schema;
      try {
        schema = await repository.conditionsSchema();
      } on HealthFailure {
        schema = null;
      }
      WearableStatusView? wearableStatus;
      try {
        wearableStatus = await repository.wearableStatus();
      } on HealthFailure {
        wearableStatus = null;
      }
      HealthTodayAggregate? aggregate;
      try {
        aggregate = await repository.loadToday(date: today);
      } on HealthFailure {
        aggregate = null;
      }
      HealthTrends? trends;
      if (support.usesHealthKit) {
        try {
          trends = await repository.loadTrends(sinceIso: _trendSinceIso());
        } on HealthFailure {
          trends = null;
        }
      }
      if (trends == null) {
        try {
          trends = await repository.loadServerTrends(
            sinceIso: _trendSinceDate(days: 14),
            untilIso: today,
          );
        } on HealthFailure {
          trends = null;
        }
      }
      if (!snapshot.offline &&
          snapshot.habits.isEmpty &&
          snapshot.conditions.isEmpty &&
          snapshot.contraindications.isEmpty &&
          readiness == null &&
          !(aggregate?.hasAnything ?? false)) {
        return const HealthHabitsEmpty();
      }
      if (snapshot.offline) {
        return HealthHabitsOffline(
          habits: snapshot.habits,
          conditions: snapshot.conditions,
          contraindications: snapshot.contraindications,
          readiness: readiness,
          trends: trends,
          usesHealthKit: support.usesHealthKit,
          wearablePermissionGranted: permission,
          todayAggregate: aggregate,
          conditionSchema: schema,
          wearableStatus: wearableStatus,
        );
      }
      return HealthHabitsPopulated(
        habits: snapshot.habits,
        conditions: snapshot.conditions,
        contraindications: snapshot.contraindications,
        readiness: readiness,
        trends: trends,
        usesHealthKit: support.usesHealthKit,
        wearablePermissionGranted: permission,
        todayAggregate: aggregate,
        conditionSchema: schema,
        wearableStatus: wearableStatus,
      );
    } on HealthFailure {
      return const HealthHabitsError();
    }
  }

  String _trendSinceIso() => DateTime.now()
      .toUtc()
      .subtract(const Duration(days: 7))
      .toIso8601String();

  String _trendSinceDate({required int days}) =>
      todayLocalDate(DateTime.now().subtract(Duration(days: days)));

  /// Re-loads the snapshot from the repository.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<HealthHabitsRepository> _repository() =>
      ref.read(healthHabitsRepositoryProvider.future);

  List<HabitCard> _replaceHabit(List<HabitCard> habits, HabitCard updated) => [
    for (final habit in habits)
      if (habit.id == updated.id) updated else habit,
  ];

  /// Logs a habit check-in optimistically; rolls back to the previous card
  /// when the repository rejects the write.
  Future<bool> logHabit({
    required String habitId,
    required HabitCheckInStatus status,
    required String dateIso,
  }) async {
    final current = state.value;
    if (current is! HealthHabitsData) return false;
    final index = current.habits.indexWhere((habit) => habit.id == habitId);
    if (index < 0) return false;
    final previous = current.habits[index];
    final loggedAt = DateTime.now().toUtc().toIso8601String();
    final optimistic = previous.copyWith(
      todayStatus: status,
      todayDate: dateIso,
      todayLoggedAt: loggedAt,
      history14d: {...previous.history14d, dateIso: status},
    );
    state = AsyncData(
      current.copyWith(habits: _replaceHabit(current.habits, optimistic)),
    );
    try {
      final repository = await _repository();
      final updated = await repository.logHabit(
        habitId: habitId,
        date: dateIso,
        status: status.wireValue,
        clientEventId: habitCheckInEventId(
          habitId: habitId,
          dateIso: dateIso,
          status: status,
        ),
      );
      final latest = state.value;
      if (latest is HealthHabitsData) {
        final backendHasToday =
            updated.todayStatus != null || updated.history14d.isNotEmpty;
        final merged = updated.copyWith(
          todayStatus: backendHasToday
              ? (updated.todayStatus ?? status)
              : status,
          todayDate: updated.todayDate ?? dateIso,
          todayLoggedAt: updated.todayLoggedAt ?? loggedAt,
          history14d: backendHasToday
              ? {...updated.history14d, dateIso: updated.todayStatus ?? status}
              : {...previous.history14d, dateIso: status},
        );
        state = AsyncData(
          latest.copyWith(habits: _replaceHabit(latest.habits, merged)),
        );
      }
      return true;
    } on Object {
      final latest = state.value;
      if (latest is HealthHabitsData) {
        final now = latest.habits.firstWhere(
          (habit) => habit.id == habitId,
          orElse: () => optimistic,
        );
        if (now.todayStatus == status && now.todayDate == dateIso) {
          state = AsyncData(
            latest.copyWith(habits: _replaceHabit(latest.habits, previous)),
          );
        }
      }
      return false;
    }
  }

  /// Undoes a checked-in habit optimistically (clears today's status).
  Future<bool> undoHabitLog({
    required String habitId,
    required String dateIso,
  }) async {
    final current = state.value;
    if (current is! HealthHabitsData) return false;
    final index = current.habits.indexWhere((habit) => habit.id == habitId);
    if (index < 0) return false;
    final previous = current.habits[index];
    final history = {...previous.history14d}..remove(dateIso);
    final cleared = previous.copyWith(
      clearTodayStatus: true,
      clearTodayDate: true,
      clearTodayLoggedAt: true,
      history14d: history,
    );
    state = AsyncData(
      current.copyWith(habits: _replaceHabit(current.habits, cleared)),
    );
    try {
      final repository = await _repository();
      final updated = await repository.undoHabitLog(
        habitId: habitId,
        date: dateIso,
      );
      final latest = state.value;
      if (latest is HealthHabitsData) {
        final merged = updated.copyWith(
          clearTodayStatus: updated.todayStatus == null,
          clearTodayDate: updated.todayStatus == null,
          clearTodayLoggedAt: updated.todayStatus == null,
          history14d: updated.todayStatus == null
              ? history
              : updated.history14d,
        );
        state = AsyncData(
          latest.copyWith(habits: _replaceHabit(latest.habits, merged)),
        );
      }
      return true;
    } on Object {
      final latest = state.value;
      if (latest is HealthHabitsData) {
        state = AsyncData(
          latest.copyWith(habits: _replaceHabit(latest.habits, previous)),
        );
      }
      return false;
    }
  }

  /// Edits a habit's copy/actions or pauses/resumes it.
  Future<bool> updateHabit(
    String habitId, {
    String? title,
    String? anchorEvent,
    String? seedAction,
    String? targetAction,
    bool? active,
  }) async {
    try {
      final repository = await _repository();
      final updated = await repository.updateHabit(
        habitId,
        title: title,
        anchorEvent: anchorEvent,
        seedAction: seedAction,
        targetAction: targetAction,
        active: active,
      );
      final current = state.value;
      if (current is HealthHabitsData) {
        final existing = current.habits.firstWhere(
          (habit) => habit.id == habitId,
          orElse: () => updated,
        );
        final merged = existing.copyWith(
          title: updated.title,
          anchorEvent: updated.anchorEvent,
          seedAction: updated.seedAction,
          targetAction: updated.targetAction,
          active: active ?? updated.active,
          stage: updated.stage,
        );
        state = AsyncData(
          current.copyWith(
            habits: _replaceHabit(current.habits, merged),
          ),
        );
      }
      return true;
    } on Object {
      return false;
    }
  }

  /// Pauses a habit (keeps history, hides from today's checklist).
  Future<bool> pauseHabit(String habitId) =>
      updateHabit(habitId, active: false);

  /// Resumes a paused habit.
  Future<bool> resumeHabit(String habitId) =>
      updateHabit(habitId, active: true);

  /// Deletes a habit.
  Future<bool> deleteHabit(String habitId) async {
    try {
      final repository = await _repository();
      await repository.deleteHabit(habitId);
      final current = state.value;
      if (current is HealthHabitsData) {
        state = AsyncData(
          current.copyWith(
            habits: [
              for (final habit in current.habits)
                if (habit.id != habitId) habit,
            ],
          ),
        );
      }
      return true;
    } on Object {
      return false;
    }
  }

  /// Activates an incubated habit; the UI re-renders from the response.
  ///
  /// Returns true when activation moved the habit out of the incubator;
  /// false when the backend returned the unchanged incubator snapshot for a
  /// busy building slot (plan D8).
  Future<bool> activateHabit(String habitId) async {
    try {
      final repository = await _repository();
      final updated = await repository.activateHabit(habitId);
      await refresh();
      final current = state.value;
      final moved = updated.stage != HabitStage.incubator;
      if (current is HealthHabitsData && !moved) {
        state = AsyncData(current.copyWith(activationRefused: true));
      }
      return moved;
    } on Object {
      return false;
    }
  }

  /// Creates a new habit (backend routes it to seed or incubator).
  Future<bool> addHabit({
    required String title,
    required String pillarId,
    required String anchorEvent,
    required String seedAction,
    required String targetAction,
  }) async {
    try {
      final repository = await _repository();
      final created = await repository.createHabit(
        title: title,
        pillarId: pillarId,
        anchorEvent: anchorEvent,
        seedAction: seedAction,
        targetAction: targetAction,
      );
      lastAddedStage = created.stage;
      await refresh();
      return true;
    } on Object {
      return false;
    }
  }

  /// Asks the native host for HealthKit read permission, then refreshes the
  /// trends and wearable faces from the host verdict.
  Future<bool> connectWearable() async {
    try {
      final repository = await _repository();
      final granted = await repository.requestHealthPermissions();
      await repository.saveWearablePermission(granted);
      final current = state.value;
      if (current is HealthHabitsData) {
        state = AsyncData(
          current.copyWith(wearablePermissionGranted: granted),
        );
      }
      if (granted) {
        try {
          final trends = await repository.loadTrends(
            sinceIso: _trendSinceIso(),
          );
          final next = state.value;
          if (next is HealthHabitsData) {
            state = AsyncData(
              trends == null
                  ? next.copyWith(clearTrends: true)
                  : next.copyWith(trends: trends),
            );
          }
        } on HealthFailure {
          // Trends stay empty; the wearable face still shows connected.
        }
        try {
          final status = await repository.wearableStatus();
          final next = state.value;
          if (status != null && next is HealthHabitsData) {
            state = AsyncData(next.copyWith(wearableStatus: status));
          }
        } on HealthFailure {
          // Status stays as previously loaded.
        }
      }
      return granted;
    } on Object {
      return false;
    }
  }

  /// Issues a new custom ingest token (null when unavailable/offline).
  Future<WearableIngestToken?> createIngestToken() async {
    try {
      final repository = await _repository();
      final token = await repository.createIngestToken();
      if (token == null) return null;
      final current = state.value;
      if (current is HealthHabitsData) {
        final status = current.wearableStatus;
        state = AsyncData(
          current.copyWith(
            ingestToken: token,
            wearableStatus: status == null
                ? null
                : WearableStatusView(
                    connected: status.connected,
                    provider: status.provider,
                    lastSyncedAt: status.lastSyncedAt,
                    available: status.available,
                    ingestTokenActive: true,
                  ),
          ),
        );
      }
      return token;
    } on Object {
      return null;
    }
  }

  /// Revokes the active custom ingest token.
  Future<bool> revokeIngestToken() async {
    try {
      final repository = await _repository();
      await repository.revokeIngestToken();
      final current = state.value;
      if (current is HealthHabitsData) {
        final status = current.wearableStatus;
        state = AsyncData(
          current.copyWith(
            clearIngestToken: true,
            wearableStatus: status == null
                ? null
                : WearableStatusView(
                    connected: status.connected,
                    provider: status.provider,
                    lastSyncedAt: status.lastSyncedAt,
                    available: status.available,
                  ),
          ),
        );
      }
      return true;
    } on Object {
      return false;
    }
  }

  /// Dismisses the ephemeral ingest token from state.
  void clearIngestToken() {
    final current = state.value;
    if (current is HealthHabitsData && current.ingestToken != null) {
      state = AsyncData(current.copyWith(clearIngestToken: true));
    }
  }
}
