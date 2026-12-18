//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DriftSettingsDto {
  /// Returns a new [DriftSettingsDto] instance.
  DriftSettingsDto({
    required this.enabled,
    required this.graceMinutes,
    required this.sensitivity,
    this.updatedAt,
  });

  /// Whether drift interceptors are enabled.
  bool enabled;

  /// Grace period in minutes (0–120).
  int graceMinutes;

  /// `low|medium|high`.
  String sensitivity;

  /// Last write instant (RFC 3339); omitted on PUT.
  String? updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DriftSettingsDto &&
          other.enabled == enabled &&
          other.graceMinutes == graceMinutes &&
          other.sensitivity == sensitivity &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (enabled.hashCode) +
      (graceMinutes.hashCode) +
      (sensitivity.hashCode) +
      (updatedAt == null ? 0 : updatedAt!.hashCode);

  @override
  String toString() =>
      'DriftSettingsDto[enabled=$enabled, graceMinutes=$graceMinutes, sensitivity=$sensitivity, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'enabled'] = this.enabled;
    json[r'grace_minutes'] = this.graceMinutes;
    json[r'sensitivity'] = this.sensitivity;
    if (this.updatedAt != null) {
      json[r'updated_at'] = this.updatedAt;
    } else {
      json[r'updated_at'] = null;
    }
    return json;
  }

  /// Returns a new [DriftSettingsDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DriftSettingsDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DriftSettingsDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DriftSettingsDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DriftSettingsDto(
        enabled: mapValueOfType<bool>(json, r'enabled')!,
        graceMinutes: mapValueOfType<int>(json, r'grace_minutes')!,
        sensitivity: mapValueOfType<String>(json, r'sensitivity')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at'),
      );
    }
    return null;
  }

  static List<DriftSettingsDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DriftSettingsDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DriftSettingsDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DriftSettingsDto> mapFromJson(dynamic json) {
    final map = <String, DriftSettingsDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DriftSettingsDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DriftSettingsDto-objects as value to a dart map
  static Map<String, List<DriftSettingsDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DriftSettingsDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DriftSettingsDto.listFromJson(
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
