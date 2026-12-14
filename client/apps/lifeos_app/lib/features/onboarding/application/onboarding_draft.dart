import 'dart:math';

/// One Boss Fight draft (Stage 3): a measurable 30-day outcome.
class OnboardingBossFight {
  /// Creates a Boss Fight draft.
  const OnboardingBossFight({
    required this.id,
    required this.pillar,
    required this.title,
  });

  /// Parses a persisted draft entry.
  factory OnboardingBossFight.fromJson(Map<String, dynamic> json) =>
      OnboardingBossFight(
        id: json['id'] as String? ?? newUuid(),
        pillar: json['pillar'] as String? ?? 'health',
        title: json['title'] as String? ?? '',
      );

  /// Client-generated id (idempotent completion sync, AC2).
  final String id;

  /// The pillar the outcome serves.
  final String pillar;

  /// The measurable outcome.
  final String title;

  /// JSON form persisted in the encrypted draft store.
  Map<String, dynamic> toJson() => {
    'id': id,
    'pillar': pillar,
    'title': title,
  };

  /// Returns a copy with the given fields replaced.
  OnboardingBossFight copyWith({String? pillar, String? title}) =>
      OnboardingBossFight(
        id: id,
        pillar: pillar ?? this.pillar,
        title: title ?? this.title,
      );
}

/// One starter micro-habit draft (Stage 3, Capacity Cap ≤ 2).
class OnboardingDailyLever {
  /// Creates a Daily Lever draft.
  const OnboardingDailyLever({
    required this.id,
    required this.parentId,
    required this.title,
  });

  /// Parses a persisted draft entry.
  factory OnboardingDailyLever.fromJson(Map<String, dynamic> json) =>
      OnboardingDailyLever(
        id: json['id'] as String? ?? newUuid(),
        parentId: json['parent_id'] as String? ?? '',
        title: json['title'] as String? ?? '',
      );

  /// Client-generated id (idempotent completion sync, AC2).
  final String id;

  /// The Boss Fight this lever supports.
  final String parentId;

  /// The gradual micro-habit.
  final String title;

  /// JSON form persisted in the encrypted draft store.
  Map<String, dynamic> toJson() => {
    'id': id,
    'parent_id': parentId,
    'title': title,
  };

  /// Returns a copy with the given fields replaced.
  OnboardingDailyLever copyWith({String? parentId, String? title}) =>
      OnboardingDailyLever(
        id: id,
        parentId: parentId ?? this.parentId,
        title: title ?? this.title,
      );
}

/// The seven pillar keys in Doc 02's canonical order.
const onboardingPillars = <String>[
  'deen',
  'business',
  'career',
  'health',
  'finance',
  'family',
  'growth',
];

/// Every wizard answer, draftable across 72-hour pauses (TASK-101 context 3).
class OnboardingDraft {
  /// Creates a full draft.
  const OnboardingDraft({
    this.started = false,
    this.stage = 0,
    this.antiVision = '',
    this.vision = const {},
    this.statements = const [''],
    this.sleepHours = '',
    this.jobHours = '',
    this.commuteHours = '',
    this.baselineHours = '',
    this.nonNegotiablesHours = '',
    this.healthBaseline = '',
    this.fixedJobSchedule = '',
    this.nonNegotiables = const [''],
    this.chronotypePreset = 'post_fajr',
    this.floors = const {},
    this.seasonName = '',
    this.bossFights = const [],
    this.dailyLevers = const [],
  });

  /// An untouched draft.
  factory OnboardingDraft.empty() => const OnboardingDraft();

  /// True once the user tapped "Begin Stage 1" (drives the Empty state).
  final bool started;

  /// The current stage (0–2).
  final int stage;

  /// Stage 1: the Anti-Vision narrative.
  final String antiVision;

  /// Stage 1: 3-Year Vision per pillar.
  final Map<String, String> vision;

  /// Stage 1: identity invariants.
  final List<String> statements;

  /// Stage 2: weekly sleep hours.
  final String sleepHours;

  /// Stage 2: fixed job hours.
  final String jobHours;

  /// Stage 2: commute hours.
  final String commuteHours;

  /// Stage 2: baseline physiology hours.
  final String baselineHours;

  /// Stage 2: anchored non-negotiable hours (recorded, not in the formula).
  final String nonNegotiablesHours;

  /// Stage 2: free-text health baseline.
  final String healthBaseline;

  /// Stage 2: free-text fixed job schedule.
  final String fixedJobSchedule;

  /// Stage 2: free-text non-negotiable anchors.
  final List<String> nonNegotiables;

  /// Stage 2: `post_fajr`, `mid_morning` or `evening`.
  final String chronotypePreset;

  /// Stage 2: weekly floor hours per pillar.
  final Map<String, String> floors;

  /// Stage 3: the Active Season name.
  final String seasonName;

  /// Stage 3: 1–3 Boss Fights.
  final List<OnboardingBossFight> bossFights;

  /// Stage 3: at most two starter micro-habits.
  final List<OnboardingDailyLever> dailyLevers;

  /// True when nothing has been attempted yet.
  bool get isPristine =>
      !started &&
      antiVision.isEmpty &&
      vision.isEmpty &&
      statements.every((statement) => statement.trim().isEmpty);

  /// True when Stage 1's required answers are present.
  bool get stage1Complete =>
      antiVision.trim().isNotEmpty &&
      onboardingPillars.every(
        (pillar) => (vision[pillar] ?? '').trim().isNotEmpty,
      ) &&
      statements.any((statement) => statement.trim().isNotEmpty);

  /// Returns a copy with the given fields replaced.
  OnboardingDraft copyWith({
    bool? started,
    int? stage,
    String? antiVision,
    Map<String, String>? vision,
    List<String>? statements,
    String? sleepHours,
    String? jobHours,
    String? commuteHours,
    String? baselineHours,
    String? nonNegotiablesHours,
    String? healthBaseline,
    String? fixedJobSchedule,
    List<String>? nonNegotiables,
    String? chronotypePreset,
    Map<String, String>? floors,
    String? seasonName,
    List<OnboardingBossFight>? bossFights,
    List<OnboardingDailyLever>? dailyLevers,
  }) => OnboardingDraft(
    started: started ?? this.started,
    stage: stage ?? this.stage,
    antiVision: antiVision ?? this.antiVision,
    vision: vision ?? this.vision,
    statements: statements ?? this.statements,
    sleepHours: sleepHours ?? this.sleepHours,
    jobHours: jobHours ?? this.jobHours,
    commuteHours: commuteHours ?? this.commuteHours,
    baselineHours: baselineHours ?? this.baselineHours,
    nonNegotiablesHours: nonNegotiablesHours ?? this.nonNegotiablesHours,
    healthBaseline: healthBaseline ?? this.healthBaseline,
    fixedJobSchedule: fixedJobSchedule ?? this.fixedJobSchedule,
    nonNegotiables: nonNegotiables ?? this.nonNegotiables,
    chronotypePreset: chronotypePreset ?? this.chronotypePreset,
    floors: floors ?? this.floors,
    seasonName: seasonName ?? this.seasonName,
    bossFights: bossFights ?? this.bossFights,
    dailyLevers: dailyLevers ?? this.dailyLevers,
  );

  /// JSON form persisted in the encrypted draft store.
  Map<String, dynamic> toJson() => {
    'started': started,
    'stage': stage,
    'anti_vision': antiVision,
    'vision': vision,
    'statements': statements,
    'sleep_hours': sleepHours,
    'job_hours': jobHours,
    'commute_hours': commuteHours,
    'baseline_hours': baselineHours,
    'non_negotiables_hours': nonNegotiablesHours,
    'health_baseline': healthBaseline,
    'fixed_job_schedule': fixedJobSchedule,
    'non_negotiables': nonNegotiables,
    'chronotype_preset': chronotypePreset,
    'floors': floors,
    'season_name': seasonName,
    'boss_fights': bossFights.map((fight) => fight.toJson()).toList(),
    'daily_levers': dailyLevers.map((lever) => lever.toJson()).toList(),
  };

  /// Parses a persisted draft; null when the payload is not a draft object.
  static OnboardingDraft? tryParse(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final vision = <String, String>{};
    final rawVision = raw['vision'];
    if (rawVision is Map) {
      for (final entry in rawVision.entries) {
        vision[entry.key.toString()] = entry.value?.toString() ?? '';
      }
    }
    final floors = <String, String>{};
    final rawFloors = raw['floors'];
    if (rawFloors is Map) {
      for (final entry in rawFloors.entries) {
        floors[entry.key.toString()] = entry.value?.toString() ?? '';
      }
    }
    return OnboardingDraft(
      started: raw['started'] as bool? ?? false,
      stage: raw['stage'] as int? ?? 0,
      antiVision: raw['anti_vision'] as String? ?? '',
      vision: vision,
      statements:
          (raw['statements'] as List?)
              ?.map((value) => value?.toString() ?? '')
              .toList() ??
          const [''],
      sleepHours: raw['sleep_hours'] as String? ?? '',
      jobHours: raw['job_hours'] as String? ?? '',
      commuteHours: raw['commute_hours'] as String? ?? '',
      baselineHours: raw['baseline_hours'] as String? ?? '',
      nonNegotiablesHours: raw['non_negotiables_hours'] as String? ?? '',
      healthBaseline: raw['health_baseline'] as String? ?? '',
      fixedJobSchedule: raw['fixed_job_schedule'] as String? ?? '',
      nonNegotiables:
          (raw['non_negotiables'] as List?)
              ?.map((value) => value?.toString() ?? '')
              .toList() ??
          const [''],
      chronotypePreset: raw['chronotype_preset'] as String? ?? 'post_fajr',
      floors: floors,
      seasonName: raw['season_name'] as String? ?? '',
      bossFights:
          (raw['boss_fights'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(OnboardingBossFight.fromJson)
              .toList() ??
          const [],
      dailyLevers:
          (raw['daily_levers'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(OnboardingDailyLever.fromJson)
              .toList() ??
          const [],
    );
  }
}

/// A client-generated UUID v4 (the backend upserts goals by this id).
String newUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // RFC 4122 variant
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}
