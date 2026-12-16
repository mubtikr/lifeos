/// Domain records for the Medical Conditions & Safety Constraints editor
/// (Doc 03 §3.2 Health Profile & Medical Conditions Graph, TASK-303B plan D9).
library;

import 'package:api_client/api.dart';

/// Known backend safety-constraint rule keys the editor renders as first-class
/// chips. `no_high_impact_running` is the verified backend key
/// (`NO_HIGH_IMPACT_RUNNING`, `backend/crates/domain/src/health_habits/
/// conditions.rs`).
const List<String> knownSafetyConstraintKeys = ['no_high_impact_running'];

/// A persisted medical condition card.
class ConditionCard {
  /// Creates a condition card.
  const ConditionCard({
    required this.id,
    required this.conditionName,
    required this.category,
    required this.severity,
    required this.safetyConstraints,
    required this.active,
  });

  /// Maps the generated `ConditionDto`.
  factory ConditionCard.fromDto(ConditionDto dto) => ConditionCard(
    id: dto.id,
    conditionName: dto.conditionName,
    category: dto.category,
    severity: dto.severity,
    safetyConstraints: List.unmodifiable(dto.safetyConstraints),
    active: dto.active,
  );

  /// Rehydrates a cached wire JSON map.
  static ConditionCard? fromJson(Map<String, Object?> json) {
    try {
      final dto = ConditionDto.fromJson(json);
      return dto == null ? null : ConditionCard.fromDto(dto);
    } on Object {
      return null;
    }
  }

  /// Primary key.
  final String id;

  /// Human label (e.g. "Patellofemoral knee syndrome").
  final String conditionName;

  /// `chronic | temporary | latent …` as stored.
  final String? category;

  /// `active | recovering …` as stored.
  final String? severity;

  /// Structured clinical rule keys.
  final List<String> safetyConstraints;

  /// Whether System 2 evaluates it today.
  final bool active;

  /// Serializes the wire shape (round-trips through `ConditionDto`).
  Map<String, Object?> toJson() => ConditionDto(
    active: active,
    category: category,
    conditionName: conditionName,
    id: id,
    safetyConstraints: safetyConstraints,
    severity: severity,
  ).toJson();
}

/// A currently-active safety nullification from
/// `GET /api/v1/health/conditions/contraindications`.
class ContraindicationCard {
  /// Creates a contraindication card.
  const ContraindicationCard({
    required this.key,
    required this.conditionId,
    required this.conditionName,
    required this.severity,
  });

  /// Maps the generated `ContraindicationDto`.
  factory ContraindicationCard.fromDto(ContraindicationDto dto) =>
      ContraindicationCard(
        key: dto.key,
        conditionId: dto.conditionId,
        conditionName: dto.conditionName,
        severity: dto.severity,
      );

  /// Rehydrates a cached wire JSON map.
  static ContraindicationCard? fromJson(Map<String, Object?> json) {
    try {
      final dto = ContraindicationDto.fromJson(json);
      return dto == null ? null : ContraindicationCard.fromDto(dto);
    } on Object {
      return null;
    }
  }

  /// Machine rule key, e.g. `no_high_impact_running`.
  final String key;

  /// Originating condition id.
  final String conditionId;

  /// Originating condition label.
  final String conditionName;

  /// Condition severity when known.
  final String? severity;

  /// Serializes the wire shape (round-trips through `ContraindicationDto`).
  Map<String, Object?> toJson() => ContraindicationDto(
    conditionId: conditionId,
    conditionName: conditionName,
    key: key,
    severity: severity,
  ).toJson();
}
