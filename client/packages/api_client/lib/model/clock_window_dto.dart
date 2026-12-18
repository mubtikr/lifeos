//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ClockWindowDto {
  /// Returns a new [ClockWindowDto] instance.
  ClockWindowDto({
    required this.endMinute,
    required this.startMinute,
  });

  /// Exclusive end minute.
  ///
  /// Minimum value: 0
  int endMinute;

  /// Inclusive start minute.
  ///
  /// Minimum value: 0
  int startMinute;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClockWindowDto &&
          other.endMinute == endMinute &&
          other.startMinute == startMinute;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (endMinute.hashCode) + (startMinute.hashCode);

  @override
  String toString() =>
      'ClockWindowDto[endMinute=$endMinute, startMinute=$startMinute]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'end_minute'] = this.endMinute;
    json[r'start_minute'] = this.startMinute;
    return json;
  }

  /// Returns a new [ClockWindowDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ClockWindowDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ClockWindowDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ClockWindowDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ClockWindowDto(
        endMinute: mapValueOfType<int>(json, r'end_minute')!,
        startMinute: mapValueOfType<int>(json, r'start_minute')!,
      );
    }
    return null;
  }

  static List<ClockWindowDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ClockWindowDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ClockWindowDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ClockWindowDto> mapFromJson(dynamic json) {
    final map = <String, ClockWindowDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ClockWindowDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ClockWindowDto-objects as value to a dart map
  static Map<String, List<ClockWindowDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ClockWindowDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ClockWindowDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'end_minute',
    'start_minute',
  };
}
