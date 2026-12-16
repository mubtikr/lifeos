//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BusyIntervalDto {
  /// Returns a new [BusyIntervalDto] instance.
  BusyIntervalDto({
    this.calendarId,
    required this.end,
    required this.start,
  });

  /// Calendar that owns the block.
  String? calendarId;

  /// Block end (UTC).
  DateTime end;

  /// Block start (UTC).
  DateTime start;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BusyIntervalDto &&
          other.calendarId == calendarId &&
          other.end == end &&
          other.start == start;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (calendarId == null ? 0 : calendarId!.hashCode) +
      (end.hashCode) +
      (start.hashCode);

  @override
  String toString() =>
      'BusyIntervalDto[calendarId=$calendarId, end=$end, start=$start]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.calendarId != null) {
      json[r'calendar_id'] = this.calendarId;
    } else {
      json[r'calendar_id'] = null;
    }
    json[r'end'] = this.end.toUtc().toIso8601String();
    json[r'start'] = this.start.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [BusyIntervalDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BusyIntervalDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BusyIntervalDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BusyIntervalDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BusyIntervalDto(
        calendarId: mapValueOfType<String>(json, r'calendar_id'),
        end: mapDateTime(json, r'end', r'')!,
        start: mapDateTime(json, r'start', r'')!,
      );
    }
    return null;
  }

  static List<BusyIntervalDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BusyIntervalDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BusyIntervalDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BusyIntervalDto> mapFromJson(dynamic json) {
    final map = <String, BusyIntervalDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BusyIntervalDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BusyIntervalDto-objects as value to a dart map
  static Map<String, List<BusyIntervalDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BusyIntervalDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BusyIntervalDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'end',
    'start',
  };
}
