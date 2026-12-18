//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DeenModuleDto {
  /// Returns a new [DeenModuleDto] instance.
  DeenModuleDto({
    required this.prayerLogsToday,
  });

  /// Prayer logs recorded for the date.
  int prayerLogsToday;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeenModuleDto && other.prayerLogsToday == prayerLogsToday;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (prayerLogsToday.hashCode);

  @override
  String toString() => 'DeenModuleDto[prayerLogsToday=$prayerLogsToday]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'prayer_logs_today'] = this.prayerLogsToday;
    return json;
  }

  /// Returns a new [DeenModuleDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DeenModuleDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DeenModuleDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DeenModuleDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DeenModuleDto(
        prayerLogsToday: mapValueOfType<int>(json, r'prayer_logs_today')!,
      );
    }
    return null;
  }

  static List<DeenModuleDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DeenModuleDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DeenModuleDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DeenModuleDto> mapFromJson(dynamic json) {
    final map = <String, DeenModuleDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DeenModuleDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DeenModuleDto-objects as value to a dart map
  static Map<String, List<DeenModuleDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DeenModuleDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DeenModuleDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'prayer_logs_today',
  };
}
