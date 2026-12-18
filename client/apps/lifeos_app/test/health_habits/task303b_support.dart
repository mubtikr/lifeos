/// Shared fakes and fixtures for the TASK-303B Health & Habits suites.
///
/// Test-only: no production code imports this file.
library;

import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/data/biometric_health_host.dart';
import 'package:lifeos_app/features/health_habits/data/health_cache_store.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_capacity.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/health_decimal.dart';
import 'package:lifeos_app/features/health_habits/domain/health_today.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';

/// Exact decimal shorthand for fixtures.
ExactDecimal dec(String raw) => ExactDecimal.parse(raw);

/// In-memory [HealthCache] for repository tests.
class MemoryHealthCache implements HealthCache {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String suffix) async => values[suffix];

  @override
  Future<void> write(String suffix, String payload) async {
    values[suffix] = payload;
  }
}

/// Builds a habit fixture.
HabitCard sampleHabit({
  String id = 'habit-1',
  String title = 'Read 1 page',
  String pillarId = 'pillar-health',
  HabitStage stage = HabitStage.seed,
  String momentum = '81.73',
  int consecutiveMisses = 0,
  String? consistency14dPct = '85.71',
  int continuousTargetDays = 0,
  HabitStage? nextStage = HabitStage.sprout,
  String? anchorEvent = 'Fajr',
  String? seedAction = 'read 1 physical page',
  String? targetAction = 'read 20 pages',
  UnlockCriteriaView? unlockExplanation,
}) => HabitCard(
  id: id,
  title: title,
  pillarId: pillarId,
  stage: stage,
  momentumScore: dec(momentum),
  progression: ProgressionView(
    consecutiveMisses: consecutiveMisses,
    consistency14dPct: consistency14dPct == null
        ? null
        : dec(consistency14dPct),
    continuousTargetDays: continuousTargetDays,
    nextStage: nextStage,
    sproutVolumeIncreaseMinPct: 25,
    sproutVolumeIncreaseMaxPct: 50,
  ),
  anchorEvent: anchorEvent,
  seedAction: seedAction,
  targetAction: targetAction,
  unlockExplanation: unlockExplanation,
  primaryCategoryId: null,
);

/// Builds a condition fixture.
ConditionCard sampleCondition({
  String id = 'cond-1',
  String name = 'Patellofemoral knee syndrome',
  String? category = 'chronic',
  String? severity = 'recovering',
  List<String> constraints = const ['no_high_impact_running'],
  bool active = true,
}) => ConditionCard(
  id: id,
  conditionName: name,
  category: category,
  severity: severity,
  safetyConstraints: constraints,
  active: active,
);

/// Builds a contraindication fixture.
ContraindicationCard sampleContraindication({
  String key = 'no_high_impact_running',
  String conditionId = 'cond-1',
  String conditionName = 'Patellofemoral knee syndrome',
  String? severity = 'recovering',
}) => ContraindicationCard(
  key: key,
  conditionId: conditionId,
  conditionName: conditionName,
  severity: severity,
);

/// Builds a populated trend bundle fixture.
HealthTrends sampleTrends() => HealthTrends(
  sleepHours: TrendSeries(
    points: [
      for (var day = 0; day < 7; day++)
        TrendPoint(
          at: DateTime.utc(2026, 12, day + 1, 12),
          value: 6.5 + (day % 3) * 0.4,
        ),
    ],
  ),
  hrvMs: TrendSeries(
    points: [
      for (var day = 0; day < 7; day++)
        TrendPoint(
          at: DateTime.utc(2026, 12, day + 1, 8),
          value: 45 + (day * 2),
        ),
    ],
  ),
  observedSource: 'apple_healthkit',
);

/// Fake [HealthHabitsGateway] with configurable canned data and failures.
class FakeHealthGateway implements HealthHabitsGateway {
  List<HabitCard> habits = [];
  List<ConditionCard> conditions = [];
  List<ContraindicationCard> rules = [];
  List<PillarOption> pillars = const [
    PillarOption(id: 'pillar-health', pillarKey: 'health'),
    PillarOption(id: 'pillar-knowledge', pillarKey: 'knowledge'),
  ];
  HealthFailure? failure;
  final List<String> loggedKeys = [];
  final List<String> loggedDates = [];
  final List<String> loggedStatuses = [];
  final List<String> activatedIds = [];
  final List<String> deletedLogIds = [];
  final List<String> deletedHabitIds = [];
  final List<({String habitId, bool? active, String? title})> updateCalls = [];
  final List<({String date, int subjective, double? sleepHours})>
  saveSubjectiveCalls = [];
  ReadinessState? readiness;
  HealthTodayAggregate? todaySnapshot;
  ConditionSchema? schema;
  WearableStatusView? wearable;
  WearableIngestToken? ingestToken = const WearableIngestToken(
    token: 'tok-created',
  );
  int listCalls = 0;

  void _maybeFail() {
    final pending = failure;
    if (pending != null) throw pending;
  }

  int get _buildingCount =>
      habits.where((habit) => habit.stage.isBuilding).length;

  @override
  Future<List<HabitCard>> listHabits({String? asOf}) async {
    _maybeFail();
    listCalls += 1;
    return List.of(habits);
  }

  @override
  Future<HabitCard> createHabit({
    required String title,
    required String pillarId,
    required String anchorEvent,
    required String seedAction,
    required String targetAction,
    String? primaryCategoryId,
    String? asOf,
  }) async {
    _maybeFail();
    final full = _buildingCount >= CapacityView.maxActiveBuilding;
    final created = HabitCard(
      id: 'habit-new-${habits.length + 1}',
      title: title,
      pillarId: pillarId,
      stage: full ? HabitStage.incubator : HabitStage.seed,
      momentumScore: dec('0.00'),
      progression: const ProgressionView(
        consecutiveMisses: 0,
        consistency14dPct: null,
        continuousTargetDays: 0,
        nextStage: HabitStage.sprout,
        sproutVolumeIncreaseMinPct: 25,
        sproutVolumeIncreaseMaxPct: 50,
      ),
      anchorEvent: anchorEvent,
      seedAction: seedAction,
      targetAction: targetAction,
      unlockExplanation: full
          ? UnlockCriteriaView(
              activeBuilding: _buildingCount,
              criteria: 'Unlock when both habits pass 80% stability',
              stabilityThresholdPct: 80,
            )
          : null,
      primaryCategoryId: primaryCategoryId,
    );
    habits = [created, ...habits];
    return created;
  }

  @override
  Future<HabitCard> logHabit({
    required String habitId,
    required String date,
    required String status,
    required String clientEventId,
    String? asOf,
  }) async {
    _maybeFail();
    loggedKeys.add(clientEventId);
    loggedDates.add(date);
    loggedStatuses.add(status);
    return habits.firstWhere((habit) => habit.id == habitId);
  }

  @override
  Future<HabitCard> activateHabit(String habitId, {String? asOf}) async {
    _maybeFail();
    activatedIds.add(habitId);
    final habit = habits.firstWhere((h) => h.id == habitId);
    if (_buildingCount >= CapacityView.maxActiveBuilding) {
      return habit;
    }
    final activated = HabitCard(
      id: habit.id,
      title: habit.title,
      pillarId: habit.pillarId,
      stage: HabitStage.seed,
      momentumScore: habit.momentumScore,
      progression: habit.progression,
      anchorEvent: habit.anchorEvent,
      seedAction: habit.seedAction,
      targetAction: habit.targetAction,
      unlockExplanation: null,
      primaryCategoryId: habit.primaryCategoryId,
    );
    habits = [
      for (final h in habits)
        if (h.id == habitId) activated else h,
    ];
    return activated;
  }

  @override
  Future<HabitCard> deleteHabitLog({
    required String habitId,
    required String date,
    String? asOf,
  }) async {
    _maybeFail();
    deletedLogIds.add('$habitId@$date');
    final existing = habits.firstWhere((habit) => habit.id == habitId);
    return existing.copyWith(clearTodayStatus: true);
  }

  @override
  Future<HabitCard> updateHabit(
    String habitId, {
    String? title,
    String? anchorEvent,
    String? seedAction,
    String? targetAction,
    bool? active,
    String? asOf,
  }) async {
    _maybeFail();
    updateCalls.add((habitId: habitId, active: active, title: title));
    final existing = habits.firstWhere((habit) => habit.id == habitId);
    final updated = existing.copyWith(
      title: title,
      anchorEvent: anchorEvent,
      seedAction: seedAction,
      targetAction: targetAction,
      active: active,
    );
    habits = [
      for (final habit in habits)
        if (habit.id == habitId) updated else habit,
    ];
    return updated;
  }

  @override
  Future<void> deleteHabit(String habitId) async {
    _maybeFail();
    deletedHabitIds.add(habitId);
    habits = [
      for (final habit in habits)
        if (habit.id != habitId) habit,
    ];
  }

  @override
  Future<ReadinessState?> fetchReadiness({required String date}) async {
    _maybeFail();
    return readiness;
  }

  @override
  Future<ManualReadiness?> saveSubjectiveRemote({
    required String date,
    required int subjective,
    double? sleepHours,
  }) async {
    _maybeFail();
    saveSubjectiveCalls.add((
      date: date,
      subjective: subjective,
      sleepHours: sleepHours,
    ));
    final saved = ManualReadiness(
      subjective: subjective,
      manualSleepHours: sleepHours,
    );
    readiness = saved;
    return saved;
  }

  @override
  Future<ConditionSchema?> conditionsSchema() async {
    _maybeFail();
    return schema;
  }

  @override
  Future<WearableStatusView?> wearableStatus() async {
    _maybeFail();
    return wearable;
  }

  @override
  Future<WearableIngestToken?> createIngestToken() async {
    _maybeFail();
    return ingestToken;
  }

  @override
  Future<void> revokeIngestToken() async {
    _maybeFail();
  }

  @override
  Future<HealthTodayAggregate?> todayAggregate({required String date}) async {
    _maybeFail();
    return todaySnapshot;
  }

  @override
  Future<HealthTrends?> biometricsSeries({
    required String from,
    required String to,
  }) async {
    _maybeFail();
    return null;
  }

  @override
  Future<List<ConditionCard>> listConditions() async {
    _maybeFail();
    return List.of(conditions);
  }

  @override
  Future<ConditionCard> createCondition({
    required String conditionName,
    String? category,
    String? severity,
    List<String>? safetyConstraints,
    bool? active,
  }) async {
    _maybeFail();
    final created = ConditionCard(
      id: 'cond-new-${conditions.length + 1}',
      conditionName: conditionName,
      category: category,
      severity: severity,
      safetyConstraints: List.of(safetyConstraints ?? const []),
      active: active ?? true,
    );
    conditions = [created, ...conditions];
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
    _maybeFail();
    final existing = conditions.firstWhere((c) => c.id == conditionId);
    final updated = ConditionCard(
      id: existing.id,
      conditionName: conditionName ?? existing.conditionName,
      category: category == null || category.isEmpty
          ? (category == '' ? null : existing.category)
          : category,
      severity: severity == null || severity.isEmpty
          ? (severity == '' ? null : existing.severity)
          : severity,
      safetyConstraints: safetyConstraints == null || safetyConstraints.isEmpty
          ? existing.safetyConstraints
          : List.of(safetyConstraints),
      active: active ?? existing.active,
    );
    conditions = [
      for (final c in conditions)
        if (c.id == conditionId) updated else c,
    ];
    return updated;
  }

  @override
  Future<void> deleteCondition(String conditionId) async {
    _maybeFail();
    conditions = [
      for (final c in conditions)
        if (c.id != conditionId) c,
    ];
  }

  @override
  Future<List<ContraindicationCard>> contraindications() async {
    _maybeFail();
    return List.of(rules);
  }

  @override
  Future<List<PillarOption>> listPillars() async {
    _maybeFail();
    return pillars;
  }
}

/// Fake [BiometricHealthHost] for the trends + wearable seams.
class FakeBiometricHealthHost implements BiometricHealthHost {
  bool granted = true;
  List<Map<String, Object?>> samples = const [];
  bool throwOnSamples = false;
  int permissionCalls = 0;
  final List<String> sinceRequests = [];

  @override
  Future<bool> requestPermissions() async {
    permissionCalls += 1;
    return granted;
  }

  @override
  Future<List<Map<String, Object?>>> fetchRecentSamples(String sinceIso) async {
    sinceRequests.add(sinceIso);
    if (throwOnSamples) {
      throw StateError('host unavailable');
    }
    return samples;
  }
}

/// Builds a real repository over the fakes.
CachedHealthHabitsRepository buildHealthRepository({
  required FakeHealthGateway gateway,
  required MemoryHealthCache cache,
  required FakeBiometricHealthHost host,
}) => CachedHealthHabitsRepository(gateway: gateway, cache: cache, host: host);

/// Pins the deep view controller to one state (goldens / widget tests).
class FixedHealthHabitsController extends HealthHabitsController {
  FixedHealthHabitsController(this.value);

  final HealthHabitsState value;

  @override
  Future<HealthHabitsState> build() async => value;
}

/// Convenience populated state for fixtures.
HealthHabitsPopulated samplePopulatedState({
  List<HabitCard>? habits,
  List<ConditionCard>? conditions,
  List<ContraindicationCard>? contraindications,
  ReadinessState? readiness = const ManualReadiness(
    subjective: 4,
    manualSleepHours: 7.5,
  ),
  HealthTrends? trends,
  bool usesHealthKit = false,
  bool? wearablePermissionGranted,
  bool activationRefused = false,
}) => HealthHabitsPopulated(
  habits: habits ?? [sampleHabit()],
  conditions: conditions ?? [sampleCondition()],
  contraindications: contraindications ?? [sampleContraindication()],
  readiness: readiness,
  trends: trends,
  usesHealthKit: usesHealthKit,
  wearablePermissionGranted: wearablePermissionGranted,
  activationRefused: activationRefused,
);
