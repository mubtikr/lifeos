//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateConditionRequest {
  /// Returns a new [UpdateConditionRequest] instance.
  UpdateConditionRequest({
    this.active,
    this.category,
    this.conditionName,
    this.safetyConstraints = const [],
    this.severity,
  });

  /// Activate / deactivate.
  bool? active;

  /// New category; an empty string clears it.
  String? category;

  /// New human label.
  String? conditionName;

  /// Replacement rule keys.
  List<String>? safetyConstraints;

  /// New severity; an empty string clears it.
  String? severity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateConditionRequest &&
          other.active == active &&
          other.category == category &&
          other.conditionName == conditionName &&
          _deepEquality.equals(other.safetyConstraints, safetyConstraints) &&
          other.severity == severity;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active == null ? 0 : active!.hashCode) +
      (category == null ? 0 : category!.hashCode) +
      (conditionName == null ? 0 : conditionName!.hashCode) +
      (safetyConstraints == null ? 0 : safetyConstraints!.hashCode) +
      (severity == null ? 0 : severity!.hashCode);

  @override
  String toString() =>
      'UpdateConditionRequest[active=$active, category=$category, conditionName=$conditionName, safetyConstraints=$safetyConstraints, severity=$severity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.active != null) {
      json[r'active'] = this.active;
    } else {
      json[r'active'] = null;
    }
    if (this.category != null) {
      json[r'category'] = this.category;
    } else {
      json[r'category'] = null;
    }
    if (this.conditionName != null) {
      json[r'condition_name'] = this.conditionName;
    } else {
      json[r'condition_name'] = null;
    }
    if (this.safetyConstraints != null) {
      json[r'safety_constraints'] = this.safetyConstraints;
    } else {
      json[r'safety_constraints'] = null;
    }
    if (this.severity != null) {
      json[r'severity'] = this.severity;
    } else {
      json[r'severity'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateConditionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateConditionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateConditionRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateConditionRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateConditionRequest(
        active: mapValueOfType<bool>(json, r'active'),
        category: mapValueOfType<String>(json, r'category'),
        conditionName: mapValueOfType<String>(json, r'condition_name'),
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

  static List<UpdateConditionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateConditionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateConditionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateConditionRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateConditionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateConditionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateConditionRequest-objects as value to a dart map
  static Map<String, List<UpdateConditionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateConditionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateConditionRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{};
}
