//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConditionDto {
  /// Returns a new [ConditionDto] instance.
  ConditionDto({
    required this.active,
    this.category,
    required this.conditionName,
    required this.id,
    this.safetyConstraints = const [],
    this.severity,
  });

  /// Whether System 2 evaluates it today.
  bool active;

  /// chronic | temporary | latent … .
  String? category;

  /// Human label.
  String conditionName;

  /// Primary key.
  String id;

  /// Structured clinical rule keys.
  List<String> safetyConstraints;

  /// active | recovering … .
  String? severity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConditionDto &&
          other.active == active &&
          other.category == category &&
          other.conditionName == conditionName &&
          other.id == id &&
          _deepEquality.equals(other.safetyConstraints, safetyConstraints) &&
          other.severity == severity;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active.hashCode) +
      (category == null ? 0 : category!.hashCode) +
      (conditionName.hashCode) +
      (id.hashCode) +
      (safetyConstraints.hashCode) +
      (severity == null ? 0 : severity!.hashCode);

  @override
  String toString() =>
      'ConditionDto[active=$active, category=$category, conditionName=$conditionName, id=$id, safetyConstraints=$safetyConstraints, severity=$severity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active'] = this.active;
    if (this.category != null) {
      json[r'category'] = this.category;
    } else {
      json[r'category'] = null;
    }
    json[r'condition_name'] = this.conditionName;
    json[r'id'] = this.id;
    json[r'safety_constraints'] = this.safetyConstraints;
    if (this.severity != null) {
      json[r'severity'] = this.severity;
    } else {
      json[r'severity'] = null;
    }
    return json;
  }

  /// Returns a new [ConditionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConditionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ConditionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ConditionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ConditionDto(
        active: mapValueOfType<bool>(json, r'active')!,
        category: mapValueOfType<String>(json, r'category'),
        conditionName: mapValueOfType<String>(json, r'condition_name')!,
        id: mapValueOfType<String>(json, r'id')!,
        safetyConstraints: json[r'safety_constraints'] is Iterable
            ? (json[r'safety_constraints'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        severity: mapValueOfType<String>(json, r'severity'),
      );
    }
    return null;
  }

  static List<ConditionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ConditionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConditionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConditionDto> mapFromJson(dynamic json) {
    final map = <String, ConditionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConditionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConditionDto-objects as value to a dart map
  static Map<String, List<ConditionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ConditionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConditionDto.listFromJson(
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
    'condition_name',
    'id',
    'safety_constraints',
  };
}
