//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DistractionBlockerSettingsDto {
  /// Returns a new [DistractionBlockerSettingsDto] instance.
  DistractionBlockerSettingsDto({
    required this.available,
    required this.enabled,
    this.reason,
  });

  /// Whether the server accepts the toggle (always true when configured).
  bool available;

  /// Persisted opt-in value; enforcement happens on the client's Focus Shield.
  bool enabled;

  /// Optional machine reason when unavailable.
  String? reason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DistractionBlockerSettingsDto &&
          other.available == available &&
          other.enabled == enabled &&
          other.reason == reason;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (available.hashCode) +
      (enabled.hashCode) +
      (reason == null ? 0 : reason!.hashCode);

  @override
  String toString() =>
      'DistractionBlockerSettingsDto[available=$available, enabled=$enabled, reason=$reason]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'available'] = this.available;
    json[r'enabled'] = this.enabled;
    if (this.reason != null) {
      json[r'reason'] = this.reason;
    } else {
      json[r'reason'] = null;
    }
    return json;
  }

  /// Returns a new [DistractionBlockerSettingsDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DistractionBlockerSettingsDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DistractionBlockerSettingsDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DistractionBlockerSettingsDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DistractionBlockerSettingsDto(
        available: mapValueOfType<bool>(json, r'available')!,
        enabled: mapValueOfType<bool>(json, r'enabled')!,
        reason: mapValueOfType<String>(json, r'reason'),
      );
    }
    return null;
  }

  static List<DistractionBlockerSettingsDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DistractionBlockerSettingsDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DistractionBlockerSettingsDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DistractionBlockerSettingsDto> mapFromJson(dynamic json) {
    final map = <String, DistractionBlockerSettingsDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DistractionBlockerSettingsDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DistractionBlockerSettingsDto-objects as value to a dart map
  static Map<String, List<DistractionBlockerSettingsDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DistractionBlockerSettingsDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DistractionBlockerSettingsDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'available',
    'enabled',
  };
}
