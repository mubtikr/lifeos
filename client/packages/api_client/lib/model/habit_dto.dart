//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HabitDto {
  /// Returns a new [HabitDto] instance.
  HabitDto({
    required this.active,
    this.anchorEvent,
    required this.archived,
    this.archivedAt,
    required this.id,
    required this.momentumScore,
    required this.pillarId,
    this.primaryCategoryId,
    required this.progression,
    this.seedAction,
    required this.stage,
    this.targetAction,
    required this.title,
    required this.today,
    this.unlockExplanation,
  });

  /// Whether the habit is active (not archived).
  bool active;

  /// Stored anchor event.
  String? anchorEvent;

  /// Whether the habit has been archived.
  bool archived;

  /// Archive instant, when archived.
  DateTime? archivedAt;

  /// Primary key.
  String id;

  /// 0-100 momentum score as a decimal string, e.g. `\"81.73\"`.
  String momentumScore;

  /// Owning life pillar.
  String pillarId;

  /// Optional category tag.
  String? primaryCategoryId;

  /// Progression projection.
  ProgressionDto progression;

  /// Stored micro-action.
  String? seedAction;

  /// `incubator` | `seed` | `sprout` | `rooted` | `maintenance`.
  String stage;

  /// Stored full operational action.
  String? targetAction;

  /// Habit name.
  String title;

  /// Today's check-in state.
  HabitTodayDto today;

  /// Present when the habit waits in the incubator.
  UnlockCriteriaDto? unlockExplanation;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitDto &&
          other.active == active &&
          other.anchorEvent == anchorEvent &&
          other.archived == archived &&
          other.archivedAt == archivedAt &&
          other.id == id &&
          other.momentumScore == momentumScore &&
          other.pillarId == pillarId &&
          other.primaryCategoryId == primaryCategoryId &&
          other.progression == progression &&
          other.seedAction == seedAction &&
          other.stage == stage &&
          other.targetAction == targetAction &&
          other.title == title &&
          other.today == today &&
          other.unlockExplanation == unlockExplanation;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active.hashCode) +
      (anchorEvent == null ? 0 : anchorEvent!.hashCode) +
      (archived.hashCode) +
      (archivedAt == null ? 0 : archivedAt!.hashCode) +
      (id.hashCode) +
      (momentumScore.hashCode) +
      (pillarId.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (progression.hashCode) +
      (seedAction == null ? 0 : seedAction!.hashCode) +
      (stage.hashCode) +
      (targetAction == null ? 0 : targetAction!.hashCode) +
      (title.hashCode) +
      (today.hashCode) +
      (unlockExplanation == null ? 0 : unlockExplanation!.hashCode);

  @override
  String toString() =>
      'HabitDto[active=$active, anchorEvent=$anchorEvent, archived=$archived, archivedAt=$archivedAt, id=$id, momentumScore=$momentumScore, pillarId=$pillarId, primaryCategoryId=$primaryCategoryId, progression=$progression, seedAction=$seedAction, stage=$stage, targetAction=$targetAction, title=$title, today=$today, unlockExplanation=$unlockExplanation]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active'] = this.active;
    if (this.anchorEvent != null) {
      json[r'anchor_event'] = this.anchorEvent;
    } else {
      json[r'anchor_event'] = null;
    }
    json[r'archived'] = this.archived;
    if (this.archivedAt != null) {
      json[r'archived_at'] = this.archivedAt!.toUtc().toIso8601String();
    } else {
      json[r'archived_at'] = null;
    }
    json[r'id'] = this.id;
    json[r'momentum_score'] = this.momentumScore;
    json[r'pillar_id'] = this.pillarId;
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    json[r'progression'] = this.progression;
    if (this.seedAction != null) {
      json[r'seed_action'] = this.seedAction;
    } else {
      json[r'seed_action'] = null;
    }
    json[r'stage'] = this.stage;
    if (this.targetAction != null) {
      json[r'target_action'] = this.targetAction;
    } else {
      json[r'target_action'] = null;
    }
    json[r'title'] = this.title;
    json[r'today'] = this.today;
    if (this.unlockExplanation != null) {
      json[r'unlock_explanation'] = this.unlockExplanation;
    } else {
      json[r'unlock_explanation'] = null;
    }
    return json;
  }

  /// Returns a new [HabitDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HabitDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HabitDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HabitDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HabitDto(
        active: mapValueOfType<bool>(json, r'active')!,
        anchorEvent: mapValueOfType<String>(json, r'anchor_event'),
        archived: mapValueOfType<bool>(json, r'archived')!,
        archivedAt: mapDateTime(json, r'archived_at', r''),
        id: mapValueOfType<String>(json, r'id')!,
        momentumScore: mapValueOfType<String>(json, r'momentum_score')!,
        pillarId: mapValueOfType<String>(json, r'pillar_id')!,
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        progression: ProgressionDto.fromJson(json[r'progression'])!,
        seedAction: mapValueOfType<String>(json, r'seed_action'),
        stage: mapValueOfType<String>(json, r'stage')!,
        targetAction: mapValueOfType<String>(json, r'target_action'),
        title: mapValueOfType<String>(json, r'title')!,
        today: HabitTodayDto.fromJson(json[r'today'])!,
        unlockExplanation:
            UnlockCriteriaDto.fromJson(json[r'unlock_explanation']),
      );
    }
    return null;
  }

  static List<HabitDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HabitDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HabitDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HabitDto> mapFromJson(dynamic json) {
    final map = <String, HabitDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HabitDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HabitDto-objects as value to a dart map
  static Map<String, List<HabitDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HabitDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HabitDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'active',
    'archived',
    'id',
    'momentum_score',
    'pillar_id',
    'progression',
    'stage',
    'title',
    'today',
  };
}
