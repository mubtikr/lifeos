//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CalendarEventDto {
  /// Returns a new [CalendarEventDto] instance.
  CalendarEventDto({
    required this.allDay,
    this.calendarId,
    required this.end,
    required this.isOwned,
    this.lifeosEventId,
    this.location,
    this.notes,
    this.providerEventId,
    required this.start,
    required this.title,
  });

  /// All-day flag.
  bool allDay;

  /// Calendar id (`primary` for Google).
  String? calendarId;

  /// End instant (UTC).
  DateTime end;

  /// True when LifeOS created the event (carries `lifeos_event_id`).
  bool isOwned;

  /// Ownership tag (`lifeos:<uuid>`), absent on external events.
  String? lifeosEventId;

  /// Optional location.
  String? location;

  /// Optional notes.
  String? notes;

  /// Provider-native event id.
  String? providerEventId;

  /// Start instant (UTC).
  DateTime start;

  /// Event title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CalendarEventDto &&
          other.allDay == allDay &&
          other.calendarId == calendarId &&
          other.end == end &&
          other.isOwned == isOwned &&
          other.lifeosEventId == lifeosEventId &&
          other.location == location &&
          other.notes == notes &&
          other.providerEventId == providerEventId &&
          other.start == start &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (allDay.hashCode) +
      (calendarId == null ? 0 : calendarId!.hashCode) +
      (end.hashCode) +
      (isOwned.hashCode) +
      (lifeosEventId == null ? 0 : lifeosEventId!.hashCode) +
      (location == null ? 0 : location!.hashCode) +
      (notes == null ? 0 : notes!.hashCode) +
      (providerEventId == null ? 0 : providerEventId!.hashCode) +
      (start.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'CalendarEventDto[allDay=$allDay, calendarId=$calendarId, end=$end, isOwned=$isOwned, lifeosEventId=$lifeosEventId, location=$location, notes=$notes, providerEventId=$providerEventId, start=$start, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'all_day'] = this.allDay;
    if (this.calendarId != null) {
      json[r'calendar_id'] = this.calendarId;
    } else {
      json[r'calendar_id'] = null;
    }
    json[r'end'] = this.end.toUtc().toIso8601String();
    json[r'is_owned'] = this.isOwned;
    if (this.lifeosEventId != null) {
      json[r'lifeos_event_id'] = this.lifeosEventId;
    } else {
      json[r'lifeos_event_id'] = null;
    }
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
    if (this.providerEventId != null) {
      json[r'provider_event_id'] = this.providerEventId;
    } else {
      json[r'provider_event_id'] = null;
    }
    json[r'start'] = this.start.toUtc().toIso8601String();
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [CalendarEventDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CalendarEventDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CalendarEventDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CalendarEventDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CalendarEventDto(
        allDay: mapValueOfType<bool>(json, r'all_day')!,
        calendarId: mapValueOfType<String>(json, r'calendar_id'),
        end: mapDateTime(json, r'end', r'')!,
        isOwned: mapValueOfType<bool>(json, r'is_owned')!,
        lifeosEventId: mapValueOfType<String>(json, r'lifeos_event_id'),
        location: mapValueOfType<String>(json, r'location'),
        notes: mapValueOfType<String>(json, r'notes'),
        providerEventId: mapValueOfType<String>(json, r'provider_event_id'),
        start: mapDateTime(json, r'start', r'')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<CalendarEventDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CalendarEventDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CalendarEventDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CalendarEventDto> mapFromJson(dynamic json) {
    final map = <String, CalendarEventDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CalendarEventDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CalendarEventDto-objects as value to a dart map
  static Map<String, List<CalendarEventDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CalendarEventDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CalendarEventDto.listFromJson(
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
    'end',
    'is_owned',
    'start',
    'title',
  };
}
