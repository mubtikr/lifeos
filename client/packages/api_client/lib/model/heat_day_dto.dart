//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HeatDayDto {
  /// Returns a new [HeatDayDto] instance.
  HeatDayDto({
    required this.date,
    required this.missed,
    required this.performed,
  });

  /// Calendar date.
  DateTime date;

  /// Logged prayers that were missed.
  ///
  /// Minimum value: 0
  int missed;

  /// Logged prayers that were performed.
  ///
  /// Minimum value: 0
  int performed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HeatDayDto &&
          other.date == date &&
          other.missed == missed &&
          other.performed == performed;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) + (missed.hashCode) + (performed.hashCode);

  @override
  String toString() =>
      'HeatDayDto[date=$date, missed=$missed, performed=$performed]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    json[r'missed'] = this.missed;
    json[r'performed'] = this.performed;
    return json;
  }

  /// Returns a new [HeatDayDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HeatDayDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HeatDayDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HeatDayDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HeatDayDto(
        date: mapDateTime(json, r'date', r'')!,
        missed: mapValueOfType<int>(json, r'missed')!,
        performed: mapValueOfType<int>(json, r'performed')!,
      );
    }
    return null;
  }

  static List<HeatDayDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HeatDayDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HeatDayDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HeatDayDto> mapFromJson(dynamic json) {
    final map = <String, HeatDayDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HeatDayDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HeatDayDto-objects as value to a dart map
  static Map<String, List<HeatDayDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HeatDayDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HeatDayDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'missed',
    'performed',
  };
}
