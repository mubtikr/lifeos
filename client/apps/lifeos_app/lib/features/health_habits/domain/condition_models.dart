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

/// One selectable option from `GET /api/v1/health/conditions/schema`.
class ConditionSchemaOption {
  /// Creates a schema option.
  const ConditionSchemaOption({
    required this.wire,
    this.labelEn,
    this.labelAr,
    this.unit,
  });

  /// Wire value stored on the condition / lab row.
  final String wire;

  /// Optional English label supplied by the backend.
  final String? labelEn;

  /// Optional Arabic label supplied by the backend.
  final String? labelAr;

  /// Optional unit (biomarkers only).
  final String? unit;

  /// Localized label preferring the backend labels and falling back to
  /// [fallback].
  String label({required bool isArabic, required String fallback}) {
    final preferred = isArabic ? labelAr : labelEn;
    final other = isArabic ? labelEn : labelAr;
    if (preferred != null && preferred.trim().isNotEmpty) {
      return preferred.trim();
    }
    if (other != null && other.trim().isNotEmpty) {
      return other.trim();
    }
    return fallback;
  }

  /// Tolerant parse of a string or map option.
  static ConditionSchemaOption? tryParse(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return ConditionSchemaOption(wire: raw.trim());
    }
    if (raw is Map) {
      final map = raw.cast<String, Object?>();
      final wire =
          (map['key'] ??
                  map['value'] ??
                  map['wire'] ??
                  map['code'] ??
                  map['biomarker_key'])
              ?.toString();
      if (wire == null || wire.trim().isEmpty) return null;
      return ConditionSchemaOption(
        wire: wire.trim(),
        labelEn: (map['label_en'] ?? map['name_en'] ?? map['label'])
            ?.toString(),
        labelAr: (map['label_ar'] ?? map['name_ar'])?.toString(),
        unit: map['unit']?.toString(),
      );
    }
    return null;
  }

  /// Cache JSON.
  Map<String, Object?> toJson() => {
    'wire': wire,
    if (labelEn != null) 'label_en': labelEn,
    if (labelAr != null) 'label_ar': labelAr,
    if (unit != null) 'unit': unit,
  };
}

/// Structured picks for the condition editor and lab biomarkers.
class ConditionSchema {
  /// Creates a schema.
  const ConditionSchema({
    required this.categories,
    required this.severities,
    required this.constraints,
    required this.biomarkers,
  });

  /// Offline fallback schema matching the verified backend keys.
  const ConditionSchema.fallback()
    : categories = const [
        ConditionSchemaOption(wire: 'chronic'),
        ConditionSchemaOption(wire: 'temporary'),
        ConditionSchemaOption(wire: 'latent'),
      ],
      severities = const [
        ConditionSchemaOption(wire: 'active'),
        ConditionSchemaOption(wire: 'recovering'),
        ConditionSchemaOption(wire: 'mild'),
        ConditionSchemaOption(wire: 'moderate'),
        ConditionSchemaOption(wire: 'severe'),
      ],
      constraints = const [
        ConditionSchemaOption(wire: 'no_high_impact_running'),
      ],
      biomarkers = const [
        ConditionSchemaOption(wire: 'tsh', unit: 'mIU/L'),
        ConditionSchemaOption(wire: 'free_t4', unit: 'ng/dL'),
        ConditionSchemaOption(wire: 'vitamin_d', unit: 'ng/mL'),
        ConditionSchemaOption(wire: 'ferritin', unit: 'ng/mL'),
        ConditionSchemaOption(wire: 'b12', unit: 'pg/mL'),
        ConditionSchemaOption(wire: 'hba1c', unit: '%'),
        ConditionSchemaOption(wire: 'ldl', unit: 'mg/dL'),
        ConditionSchemaOption(wire: 'hdl', unit: 'mg/dL'),
        ConditionSchemaOption(wire: 'triglycerides', unit: 'mg/dL'),
        ConditionSchemaOption(wire: 'cholesterol', unit: 'mg/dL'),
      ];

  static List<ConditionSchemaOption>? _parseList(Object? raw) {
    if (raw is! List) return null;
    final result = <ConditionSchemaOption>[];
    for (final item in raw) {
      final parsed = ConditionSchemaOption.tryParse(item);
      if (parsed != null) result.add(parsed);
    }
    return result.isEmpty ? null : List.unmodifiable(result);
  }

  /// Tolerant parse of `GET /api/v1/health/conditions/schema`.
  static ConditionSchema? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, Object?>();
    final categories =
        _parseList(map['categories'] ?? map['condition_categories']) ??
        const ConditionSchema.fallback().categories;
    final severities =
        _parseList(map['severities'] ?? map['severity_options']) ??
        const ConditionSchema.fallback().severities;
    final constraints =
        _parseList(
          map['constraints'] ??
              map['safety_constraints'] ??
              map['safety_constraint_keys'],
        ) ??
        const ConditionSchema.fallback().constraints;
    final biomarkers =
        _parseList(map['biomarkers'] ?? map['lab_biomarkers']) ??
        const ConditionSchema.fallback().biomarkers;
    return ConditionSchema(
      categories: categories,
      severities: severities,
      constraints: constraints,
      biomarkers: biomarkers,
    );
  }

  /// Condition categories (`chronic`, `temporary`, `latent`, …).
  final List<ConditionSchemaOption> categories;

  /// Severity options (`active`, `recovering`, …).
  final List<ConditionSchemaOption> severities;

  /// Structured clinical rule keys.
  final List<ConditionSchemaOption> constraints;

  /// Known lab biomarkers with optional units.
  final List<ConditionSchemaOption> biomarkers;

  /// Cache JSON.
  Map<String, Object?> toJson() => {
    'categories': [for (final option in categories) option.toJson()],
    'severities': [for (final option in severities) option.toJson()],
    'constraints': [for (final option in constraints) option.toJson()],
    'biomarkers': [for (final option in biomarkers) option.toJson()],
  };
}
