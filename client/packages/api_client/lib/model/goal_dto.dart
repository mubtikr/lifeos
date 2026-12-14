//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GoalDto {
  /// Returns a new [GoalDto] instance.
  GoalDto({
    required this.hierarchyLevel,
    required this.id,
    this.metricCurrent,
    required this.metricSourceType,
    this.metricTarget,
    this.parentId,
    required this.pillarKey,
    required this.title,
  });

  /// `0` vision, `1` mission, `2` Boss Fight, `3` Daily Lever.
  int hierarchyLevel;

  /// Primary key (client-generated on creation).
  String id;

  /// Metric current, decimal string.
  String? metricCurrent;

  /// Metric verification source.
  String metricSourceType;

  /// Metric target, decimal string.
  String? metricTarget;

  /// Parent goal id, for Daily Levers.
  String? parentId;

  /// The owning pillar.
  String pillarKey;

  /// Title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GoalDto &&
          other.hierarchyLevel == hierarchyLevel &&
          other.id == id &&
          other.metricCurrent == metricCurrent &&
          other.metricSourceType == metricSourceType &&
          other.metricTarget == metricTarget &&
          other.parentId == parentId &&
          other.pillarKey == pillarKey &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (hierarchyLevel.hashCode) +
      (id.hashCode) +
      (metricCurrent == null ? 0 : metricCurrent!.hashCode) +
      (metricSourceType.hashCode) +
      (metricTarget == null ? 0 : metricTarget!.hashCode) +
      (parentId == null ? 0 : parentId!.hashCode) +
      (pillarKey.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'GoalDto[hierarchyLevel=$hierarchyLevel, id=$id, metricCurrent=$metricCurrent, metricSourceType=$metricSourceType, metricTarget=$metricTarget, parentId=$parentId, pillarKey=$pillarKey, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'hierarchy_level'] = this.hierarchyLevel;
    json[r'id'] = this.id;
    if (this.metricCurrent != null) {
      json[r'metric_current'] = this.metricCurrent;
    } else {
      json[r'metric_current'] = null;
    }
    json[r'metric_source_type'] = this.metricSourceType;
    if (this.metricTarget != null) {
      json[r'metric_target'] = this.metricTarget;
    } else {
      json[r'metric_target'] = null;
    }
    if (this.parentId != null) {
      json[r'parent_id'] = this.parentId;
    } else {
      json[r'parent_id'] = null;
    }
    json[r'pillar_key'] = this.pillarKey;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [GoalDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GoalDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "GoalDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "GoalDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return GoalDto(
        hierarchyLevel: mapValueOfType<int>(json, r'hierarchy_level')!,
        id: mapValueOfType<String>(json, r'id')!,
        metricCurrent: mapValueOfType<String>(json, r'metric_current'),
        metricSourceType: mapValueOfType<String>(json, r'metric_source_type')!,
        metricTarget: mapValueOfType<String>(json, r'metric_target'),
        parentId: mapValueOfType<String>(json, r'parent_id'),
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<GoalDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GoalDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GoalDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GoalDto> mapFromJson(dynamic json) {
    final map = <String, GoalDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GoalDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GoalDto-objects as value to a dart map
  static Map<String, List<GoalDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GoalDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GoalDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'hierarchy_level',
    'id',
    'metric_source_type',
    'pillar_key',
    'title',
  };
}
