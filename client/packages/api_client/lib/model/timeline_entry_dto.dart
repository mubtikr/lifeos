//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TimelineEntryDto {
  /// Returns a new [TimelineEntryDto] instance.
  TimelineEntryDto({
    required this.allDay,
    this.calendarId,
    this.colorKey,
    required this.editable,
    required this.end,
    required this.id,
    required this.kind,
    this.location,
    this.notes,
    required this.start,
    required this.title,
  });

  /// All-day flag.
  bool allDay;

  /// Calendar id, when known.
  String? calendarId;

  /// Optional color key hint.
  String? colorKey;

  /// Whether this is a LifeOS-owned editable event.
  bool editable;

  /// End instant.
  DateTime end;

  /// Stable entry id (owned: `lifeos:<uuid>`, busy/proposal prefixed).
  String id;

  /// Kind: `owned|external|busy|proposal`.
  String kind;

  /// Optional location.
  String? location;

  /// Optional notes/rationale.
  String? notes;

  /// Start instant.
  DateTime start;

  /// Display title (never empty).
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineEntryDto &&
          other.allDay == allDay &&
          other.calendarId == calendarId &&
          other.colorKey == colorKey &&
          other.editable == editable &&
          other.end == end &&
          other.id == id &&
          other.kind == kind &&
          other.location == location &&
          other.notes == notes &&
          other.start == start &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (allDay.hashCode) +
      (calendarId == null ? 0 : calendarId!.hashCode) +
      (colorKey == null ? 0 : colorKey!.hashCode) +
      (editable.hashCode) +
      (end.hashCode) +
      (id.hashCode) +
      (kind.hashCode) +
      (location == null ? 0 : location!.hashCode) +
      (notes == null ? 0 : notes!.hashCode) +
      (start.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'TimelineEntryDto[allDay=$allDay, calendarId=$calendarId, colorKey=$colorKey, editable=$editable, end=$end, id=$id, kind=$kind, location=$location, notes=$notes, start=$start, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'all_day'] = this.allDay;
    if (this.calendarId != null) {
      json[r'calendar_id'] = this.calendarId;
    } else {
      json[r'calendar_id'] = null;
    }
    if (this.colorKey != null) {
      json[r'color_key'] = this.colorKey;
    } else {
      json[r'color_key'] = null;
    }
    json[r'editable'] = this.editable;
    json[r'end'] = this.end.toUtc().toIso8601String();
    json[r'id'] = this.id;
    json[r'kind'] = this.kind;
    if (this.location != null) {
      json[r'location'] = this.location;
    } else {
      json[r'location'] = null;
    }
    if (this.notes != null) {
      json[r'notes'] = this.notes;
    } else {
      json[r'notes'] = null;
    }
    json[r'start'] = this.start.toUtc().toIso8601String();
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [TimelineEntryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TimelineEntryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TimelineEntryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TimelineEntryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TimelineEntryDto(
        allDay: mapValueOfType<bool>(json, r'all_day')!,
        calendarId: mapValueOfType<String>(json, r'calendar_id'),
        colorKey: mapValueOfType<String>(json, r'color_key'),
        editable: mapValueOfType<bool>(json, r'editable')!,
        end: mapDateTime(json, r'end', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        location: mapValueOfType<String>(json, r'location'),
        notes: mapValueOfType<String>(json, r'notes'),
        start: mapDateTime(json, r'start', r'')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<TimelineEntryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TimelineEntryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TimelineEntryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TimelineEntryDto> mapFromJson(dynamic json) {
    final map = <String, TimelineEntryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TimelineEntryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TimelineEntryDto-objects as value to a dart map
  static Map<String, List<TimelineEntryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TimelineEntryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TimelineEntryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'all_day',
    'editable',
    'end',
    'id',
    'kind',
    'start',
    'title',
  };
}
