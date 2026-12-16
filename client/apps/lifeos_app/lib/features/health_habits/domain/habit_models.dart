/// Domain records for the Gradual Habit Engine views (TASK-303B plan D6–D8).
///
/// The mapper isolates the generated wire DTOs (`api_client` `HabitDto`,
/// `ProgressionDto`, `UnlockCriteriaDto`) from the widgets.
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/health_decimal.dart';

/// Backend-provided unlock explanation for an incubated habit.
class UnlockCriteriaView {
  /// Creates the unlock criteria view.
  const UnlockCriteriaView({
    required this.activeBuilding,
    required this.criteria,
    required this.stabilityThresholdPct,
  });

  /// Maps the wire DTO.
  factory UnlockCriteriaView.fromDto(UnlockCriteriaDto dto) =>
      UnlockCriteriaView(
        activeBuilding: dto.activeBuilding,
        criteria: dto.criteria,
        stabilityThresholdPct: dto.stabilityThresholdPct,
      );

  /// Building habits currently occupying the Capacity Cap.
  final int activeBuilding;

  /// Human-readable unlocking explanation from the backend.
  final String criteria;

  /// Stability threshold (%) the criteria refer to.
  final int stabilityThresholdPct;
}

/// Progression projection for the ladder and consistency readouts.
class ProgressionView {
  /// Creates the progression view.
  const ProgressionView({
    required this.consecutiveMisses,
    required this.consistency14dPct,
    required this.continuousTargetDays,
    required this.nextStage,
    required this.sproutVolumeIncreaseMinPct,
    required this.sproutVolumeIncreaseMaxPct,
  });

  /// Maps the wire DTO.
  factory ProgressionView.fromDto(ProgressionDto dto) => ProgressionView(
    consecutiveMisses: dto.consecutiveMisses,
    consistency14dPct: ExactDecimal.tryParse(dto.consistency14dPct),
    continuousTargetDays: dto.continuousTargetDays,
    nextStage: dto.nextStage == null
        ? null
        : HabitStage.fromWire(dto.nextStage),
    sproutVolumeIncreaseMinPct: dto.sproutVolumeIncreaseMinPct,
    sproutVolumeIncreaseMaxPct: dto.sproutVolumeIncreaseMaxPct,
  );

  /// Consecutive missed days at the evaluation date.
  final int consecutiveMisses;

  /// Trailing 14-day execution consistency (exact decimal %).
  final ExactDecimal? consistency14dPct;

  /// Continuous target-volume days accumulated in Rooted.
  final int continuousTargetDays;

  /// Next lifecycle stage the ladder can reach.
  final HabitStage? nextStage;

  /// Advisory sprout volume expansion lower bound (+25 %).
  final int? sproutVolumeIncreaseMinPct;

  /// Advisory sprout volume expansion upper bound (+50 %).
  final int? sproutVolumeIncreaseMaxPct;

  /// Whether two consecutive misses occurred (friction audit prompt —
  /// Doc 03 §3.3 table).
  bool get needsFrictionAudit => consecutiveMisses >= 2;
}

/// A habit row in the Health & Habits Deep View.
class HabitCard {
  /// Creates a habit card.
  const HabitCard({
    required this.id,
    required this.title,
    required this.pillarId,
    required this.stage,
    required this.momentumScore,
    required this.progression,
    required this.anchorEvent,
    required this.seedAction,
    required this.targetAction,
    required this.unlockExplanation,
    required this.primaryCategoryId,
  });

  /// Maps the generated `HabitDto`.
  factory HabitCard.fromDto(HabitDto dto) => HabitCard(
    id: dto.id,
    title: dto.title,
    pillarId: dto.pillarId,
    stage: HabitStage.fromWire(dto.stage),
    momentumScore:
        ExactDecimal.tryParse(dto.momentumScore) ?? ExactDecimal.fromInt(0),
    progression: ProgressionView.fromDto(dto.progression),
    anchorEvent: dto.anchorEvent,
    seedAction: dto.seedAction,
    targetAction: dto.targetAction,
    unlockExplanation: dto.unlockExplanation == null
        ? null
        : UnlockCriteriaView.fromDto(dto.unlockExplanation!),
    primaryCategoryId: dto.primaryCategoryId,
  );

  /// Rehydrates a cached wire JSON map.
  static HabitCard? fromJson(Map<String, Object?> json) {
    try {
      final dto = HabitDto.fromJson(json);
      return dto == null ? null : HabitCard.fromDto(dto);
    } on Object {
      return null;
    }
  }

  /// Habit primary key.
  final String id;

  /// Habit name.
  final String title;

  /// Owning life pillar UUID.
  final String pillarId;

  /// Lifecycle stage.
  final HabitStage stage;

  /// 21-day Exponential Momentum Score (exact, 0–100).
  final ExactDecimal momentumScore;

  /// Progression projection.
  final ProgressionView progression;

  /// BJ Fogg anchor event.
  final String? anchorEvent;

  /// Under-two-minute micro action (Seed phase).
  final String? seedAction;

  /// Full operational volume (Rooted / Maintenance).
  final String? targetAction;

  /// Present when the habit waits in the incubator.
  final UnlockCriteriaView? unlockExplanation;

  /// Optional cross-module category tag.
  final String? primaryCategoryId;

  /// Serializes the wire shape (pure JSON maps; round-trips through
  /// `HabitDto.fromJson`).
  Map<String, Object?> toJson() => {
    'anchor_event': anchorEvent,
    'id': id,
    'momentum_score': momentumScore.format(),
    'pillar_id': pillarId,
    'primary_category_id': primaryCategoryId,
    'progression': ProgressionDto(
      consecutiveMisses: progression.consecutiveMisses,
      consistency14dPct: progression.consistency14dPct?.format(),
      continuousTargetDays: progression.continuousTargetDays,
      nextStage: progression.nextStage?.wireValue,
      sproutVolumeIncreaseMaxPct: progression.sproutVolumeIncreaseMaxPct,
      sproutVolumeIncreaseMinPct: progression.sproutVolumeIncreaseMinPct,
    ).toJson(),
    'seed_action': seedAction,
    'stage': stage.wireValue,
    'target_action': targetAction,
    'title': title,
    'unlock_explanation': switch (unlockExplanation) {
      final criteria? => UnlockCriteriaDto(
        activeBuilding: criteria.activeBuilding,
        criteria: criteria.criteria,
        stabilityThresholdPct: criteria.stabilityThresholdPct,
      ).toJson(),
      null => null,
    },
  };
}
