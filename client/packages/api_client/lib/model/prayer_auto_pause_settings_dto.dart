//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerAutoPauseSettingsDto {
  /// Returns a new [PrayerAutoPauseSettingsDto] instance.
  PrayerAutoPauseSettingsDto({
    required this.enabled,
  });

  /// Whether Adhan auto-pauses an active Laser session cleanly.
  bool enabled;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerAutoPauseSettingsDto && other.enabled == enabled;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (enabled.hashCode);

  @override
  String toString() => 'PrayerAutoPauseSettingsDto[enabled=$enabled]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'enabled'] = this.enabled;
    return json;
  }

  /// Returns a new [PrayerAutoPauseSettingsDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerAutoPauseSettingsDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerAutoPauseSettingsDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerAutoPauseSettingsDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerAutoPauseSettingsDto(
        enabled: mapValueOfType<bool>(json, r'enabled')!,
      );
    }
    return null;
  }

  static List<PrayerAutoPauseSettingsDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerAutoPauseSettingsDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerAutoPauseSettingsDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerAutoPauseSettingsDto> mapFromJson(dynamic json) {
    final map = <String, PrayerAutoPauseSettingsDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerAutoPauseSettingsDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerAutoPauseSettingsDto-objects as value to a dart map
  static Map<String, List<PrayerAutoPauseSettingsDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerAutoPauseSettingsDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerAutoPauseSettingsDto.listFromJson(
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
  };
}
