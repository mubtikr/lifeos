//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CalendarTimelineResponse {
  /// Returns a new [CalendarTimelineResponse] instance.
  CalendarTimelineResponse({
    this.allDayEvents = const [],
    this.entries = const [],
    required this.generatedAt,
    required this.providerStatus,
  });

  /// All-day entries (also present in `entries` with `all_day = true`).
  List<TimelineEntryDto> allDayEvents;

  /// Deduped entries ordered by start.
  List<TimelineEntryDto> entries;

  /// Generation instant.
  DateTime generatedAt;

  /// Provider availability.
  TimelineProviderStatusDto providerStatus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CalendarTimelineResponse &&
          _deepEquality.equals(other.allDayEvents, allDayEvents) &&
          _deepEquality.equals(other.entries, entries) &&
          other.generatedAt == generatedAt &&
          other.providerStatus == providerStatus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (allDayEvents.hashCode) +
      (entries.hashCode) +
      (generatedAt.hashCode) +
      (providerStatus.hashCode);

  @override
  String toString() =>
      'CalendarTimelineResponse[allDayEvents=$allDayEvents, entries=$entries, generatedAt=$generatedAt, providerStatus=$providerStatus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'all_day_events'] = this.allDayEvents;
    json[r'entries'] = this.entries;
    json[r'generated_at'] = this.generatedAt.toUtc().toIso8601String();
    json[r'provider_status'] = this.providerStatus;
    return json;
  }

  /// Returns a new [CalendarTimelineResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CalendarTimelineResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CalendarTimelineResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CalendarTimelineResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CalendarTimelineResponse(
        allDayEvents: TimelineEntryDto.listFromJson(json[r'all_day_events']),
        entries: TimelineEntryDto.listFromJson(json[r'entries']),
        generatedAt: mapDateTime(json, r'generated_at', r'')!,
        providerStatus:
            TimelineProviderStatusDto.fromJson(json[r'provider_status'])!,
      );
    }
    return null;
  }

  static List<CalendarTimelineResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CalendarTimelineResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CalendarTimelineResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CalendarTimelineResponse> mapFromJson(dynamic json) {
    final map = <String, CalendarTimelineResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CalendarTimelineResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CalendarTimelineResponse-objects as value to a dart map
  static Map<String, List<CalendarTimelineResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CalendarTimelineResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CalendarTimelineResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'all_day_events',
    'entries',
    'generated_at',
    'provider_status',
  };
}
