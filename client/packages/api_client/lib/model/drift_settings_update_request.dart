//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DriftSettingsUpdateRequest {
  /// Returns a new [DriftSettingsUpdateRequest] instance.
  DriftSettingsUpdateRequest({
    required this.enabled,
    required this.graceMinutes,
    required this.sensitivity,
  });

  /// Whether drift interceptors are enabled.
  bool enabled;

  /// Grace period in minutes (0–120).
  int graceMinutes;

  /// `low|medium|high`.
  String sensitivity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DriftSettingsUpdateRequest &&
          other.enabled == enabled &&
          other.graceMinutes == graceMinutes &&
          other.sensitivity == sensitivity;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (enabled.hashCode) + (graceMinutes.hashCode) + (sensitivity.hashCode);

  @override
  String toString() =>
      'DriftSettingsUpdateRequest[enabled=$enabled, graceMinutes=$graceMinutes, sensitivity=$sensitivity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'enabled'] = this.enabled;
    json[r'grace_minutes'] = this.graceMinutes;
    json[r'sensitivity'] = this.sensitivity;
    return json;
  }

  /// Returns a new [DriftSettingsUpdateRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DriftSettingsUpdateRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DriftSettingsUpdateRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DriftSettingsUpdateRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DriftSettingsUpdateRequest(
        enabled: mapValueOfType<bool>(json, r'enabled')!,
        graceMinutes: mapValueOfType<int>(json, r'grace_minutes')!,
        sensitivity: mapValueOfType<String>(json, r'sensitivity')!,
      );
    }
    return null;
  }

  static List<DriftSettingsUpdateRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DriftSettingsUpdateRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DriftSettingsUpdateRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DriftSettingsUpdateRequest> mapFromJson(dynamic json) {
    final map = <String, DriftSettingsUpdateRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DriftSettingsUpdateRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DriftSettingsUpdateRequest-objects as value to a dart map
  static Map<String, List<DriftSettingsUpdateRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DriftSettingsUpdateRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DriftSettingsUpdateRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'enabled',
    'grace_minutes',
    'sensitivity',
  };
}
