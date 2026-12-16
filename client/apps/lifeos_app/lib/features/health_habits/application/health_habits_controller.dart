/// Health & Habits Deep View state (TASK-303B plan D3, D12).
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
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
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
  });

  /// All habits (building, incubator, maintenance).
  final List<HabitCard> habits;

  /// Medical condition cards.
  final List<ConditionCard> conditions;

  /// Currently active contraindications.
  final List<ContraindicationCard> contraindications;

  /// Readiness state, or null before the first subjective rating (plan D3).
  final ReadinessState? readiness;

  /// On-device HealthKit trend series, when available (plan D4).
  final HealthTrends? trends;

  /// Whether the running platform has the iOS HealthKit bridge host.
  final bool usesHealthKit;

  /// HealthKit authorization verdict: null = not asked yet this session.
  final bool? wearablePermissionGranted;

  /// True after an incubation activation was refused for a busy slot (D8).
  final bool activationRefused;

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
  );
}

/// Loads and mutates the Health & Habits Deep View.
@Riverpod(keepAlive: true)
class HealthHabitsController extends _$HealthHabitsController {
  @override
  Future<HealthHabitsState> build() async {
    final repository = await ref.watch(healthHabitsRepositoryProvider.future);
    final support = HealthPlatformSupport.resolve(
      ref.watch(platformCapabilitiesProvider),
    );
    try {
      final snapshot = await repository.loadSnapshot();
      final readiness = await repository.readiness();
      final permission = await repository.wearablePermission();
      HealthTrends? trends;
      if (support.usesHealthKit) {
        try {
          trends = await repository.loadTrends(sinceIso: _trendSinceIso());
        } on HealthFailure {
          trends = null;
        }
      }
      if (!snapshot.offline &&
          snapshot.habits.isEmpty &&
          snapshot.conditions.isEmpty &&
          snapshot.contraindications.isEmpty &&
          readiness == null) {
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
      );
    } on HealthFailure {
      return const HealthHabitsError();
    }
  }

  String _trendSinceIso() => DateTime.now()
      .toUtc()
      .subtract(const Duration(days: 7))
      .toIso8601String();

  /// Re-loads the snapshot from the repository.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<HealthHabitsRepository> _repository() =>
      ref.read(healthHabitsRepositoryProvider.future);

  /// Logs a habit check-in with a deterministic idempotency key.
  Future<bool> logHabit({
    required String habitId,
    required HabitCheckInStatus status,
    required String dateIso,
  }) async {
    try {
      final repository = await _repository();
      await repository.logHabit(
        habitId: habitId,
        date: dateIso,
        status: status.wireValue,
        clientEventId: habitCheckInEventId(
          habitId: habitId,
          dateIso: dateIso,
          status: status,
        ),
      );
      await refresh();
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
      await repository.createHabit(
        title: title,
        pillarId: pillarId,
        anchorEvent: anchorEvent,
        seedAction: seedAction,
        targetAction: targetAction,
      );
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
      }
      return granted;
    } on Object {
      return false;
    }
  }
}
