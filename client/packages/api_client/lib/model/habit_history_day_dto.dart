//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HabitHistoryDayDto {
  /// Returns a new [HabitHistoryDayDto] instance.
  HabitHistoryDayDto({
    required this.date,
    this.status,
  });

  /// Calendar date.
  DateTime date;

  /// Logged status, or null for an unlogged day.
  String? status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitHistoryDayDto &&
          other.date == date &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) + (status == null ? 0 : status!.hashCode);

  @override
  String toString() => 'HabitHistoryDayDto[date=$date, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    return json;
  }

  /// Returns a new [HabitHistoryDayDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HabitHistoryDayDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HabitHistoryDayDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HabitHistoryDayDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HabitHistoryDayDto(
        date: mapDateTime(json, r'date', r'')!,
        status: mapValueOfType<String>(json, r'status'),
      );
    }
    return null;
  }

  static List<HabitHistoryDayDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HabitHistoryDayDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HabitHistoryDayDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HabitHistoryDayDto> mapFromJson(dynamic json) {
    final map = <String, HabitHistoryDayDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HabitHistoryDayDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HabitHistoryDayDto-objects as value to a dart map
  static Map<String, List<HabitHistoryDayDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HabitHistoryDayDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HabitHistoryDayDto.listFromJson(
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
  };
}
