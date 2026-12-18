//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WarRoomDayDto {
  /// Returns a new [WarRoomDayDto] instance.
  WarRoomDayDto({
    required this.date,
    this.highlight,
    required this.telemetry,
  });

  /// The calendar day (`YYYY-MM-DD`).
  DateTime date;

  /// The day's Highlight, when locked.
  HighlightDto? highlight;

  /// Focus breakdown for the day.
  FocusBreakdownDto telemetry;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WarRoomDayDto &&
          other.date == date &&
          other.highlight == highlight &&
          other.telemetry == telemetry;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (highlight == null ? 0 : highlight!.hashCode) +
      (telemetry.hashCode);

  @override
  String toString() =>
      'WarRoomDayDto[date=$date, highlight=$highlight, telemetry=$telemetry]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    if (this.highlight != null) {
      json[r'highlight'] = this.highlight;
    } else {
      json[r'highlight'] = null;
    }
    json[r'telemetry'] = this.telemetry;
    return json;
  }

  /// Returns a new [WarRoomDayDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WarRoomDayDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "WarRoomDayDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "WarRoomDayDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return WarRoomDayDto(
        date: mapDateTime(json, r'date', r'')!,
        highlight: HighlightDto.fromJson(json[r'highlight']),
        telemetry: FocusBreakdownDto.fromJson(json[r'telemetry'])!,
      );
    }
    return null;
  }

  static List<WarRoomDayDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <WarRoomDayDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WarRoomDayDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WarRoomDayDto> mapFromJson(dynamic json) {
    final map = <String, WarRoomDayDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WarRoomDayDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WarRoomDayDto-objects as value to a dart map
  static Map<String, List<WarRoomDayDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<WarRoomDayDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WarRoomDayDto.listFromJson(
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
    'telemetry',
  };
}
