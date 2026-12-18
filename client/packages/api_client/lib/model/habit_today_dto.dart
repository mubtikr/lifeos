//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HabitTodayDto {
  /// Returns a new [HabitTodayDto] instance.
  HabitTodayDto({
    required this.date,
    this.loggedAt,
    this.status,
  });

  /// Local calendar day reported.
  DateTime date;

  /// Last write instant of that day's log.
  DateTime? loggedAt;

  /// `done` | `skipped` | `grace` when logged.
  String? status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitTodayDto &&
          other.date == date &&
          other.loggedAt == loggedAt &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (loggedAt == null ? 0 : loggedAt!.hashCode) +
      (status == null ? 0 : status!.hashCode);

  @override
  String toString() =>
      'HabitTodayDto[date=$date, loggedAt=$loggedAt, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    if (this.loggedAt != null) {
      json[r'logged_at'] = this.loggedAt!.toUtc().toIso8601String();
    } else {
      json[r'logged_at'] = null;
    }
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    return json;
  }

  /// Returns a new [HabitTodayDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HabitTodayDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HabitTodayDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HabitTodayDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HabitTodayDto(
        date: mapDateTime(json, r'date', r'')!,
        loggedAt: mapDateTime(json, r'logged_at', r''),
        status: mapValueOfType<String>(json, r'status'),
      );
    }
    return null;
  }

  static List<HabitTodayDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HabitTodayDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HabitTodayDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HabitTodayDto> mapFromJson(dynamic json) {
    final map = <String, HabitTodayDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HabitTodayDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HabitTodayDto-objects as value to a dart map
  static Map<String, List<HabitTodayDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HabitTodayDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HabitTodayDto.listFromJson(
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
