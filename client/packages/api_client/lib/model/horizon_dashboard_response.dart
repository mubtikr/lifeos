//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HorizonDashboardResponse {
  /// Returns a new [HorizonDashboardResponse] instance.
  HorizonDashboardResponse({
    required this.calendar,
    this.connectors = const [],
    required this.date,
    required this.generatedAt,
    this.highlight,
    this.laser,
    required this.prayer,
    required this.proposalsCount,
    required this.queues,
    required this.telemetry,
    required this.tzOffsetMinutes,
  });

  /// Deduped calendar timeline for the local day.
  CalendarTimelineResponse calendar;

  /// Registered ClickUp workspaces, secrets redacted.
  List<WorkspaceDto> connectors;

  /// The resolved calendar day (`YYYY-MM-DD`).
  DateTime date;

  /// Generation instant.
  DateTime generatedAt;

  /// The day's Highlight, when locked.
  HighlightDto? highlight;

  /// The live active Laser session, when one exists.
  LaserSessionDto? laser;

  /// Per-prayer summary for the day (all five prayers always present).
  PrayerSummaryResponse prayer;

  /// Count of pending supervisor schedule proposals.
  ///
  /// Minimum value: 0
  int proposalsCount;

  /// Queue badge counts.
  HorizonQueuesDto queues;

  /// Focus breakdown for the day.
  FocusBreakdownDto telemetry;

  /// UTC offset in minutes used to bound the calendar day (east-positive).
  int tzOffsetMinutes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HorizonDashboardResponse &&
          other.calendar == calendar &&
          _deepEquality.equals(other.connectors, connectors) &&
          other.date == date &&
          other.generatedAt == generatedAt &&
          other.highlight == highlight &&
          other.laser == laser &&
          other.prayer == prayer &&
          other.proposalsCount == proposalsCount &&
          other.queues == queues &&
          other.telemetry == telemetry &&
          other.tzOffsetMinutes == tzOffsetMinutes;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (calendar.hashCode) +
      (connectors.hashCode) +
      (date.hashCode) +
      (generatedAt.hashCode) +
      (highlight == null ? 0 : highlight!.hashCode) +
      (laser == null ? 0 : laser!.hashCode) +
      (prayer.hashCode) +
      (proposalsCount.hashCode) +
      (queues.hashCode) +
      (telemetry.hashCode) +
      (tzOffsetMinutes.hashCode);

  @override
  String toString() =>
      'HorizonDashboardResponse[calendar=$calendar, connectors=$connectors, date=$date, generatedAt=$generatedAt, highlight=$highlight, laser=$laser, prayer=$prayer, proposalsCount=$proposalsCount, queues=$queues, telemetry=$telemetry, tzOffsetMinutes=$tzOffsetMinutes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'calendar'] = this.calendar;
    json[r'connectors'] = this.connectors;
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    json[r'generated_at'] = this.generatedAt.toUtc().toIso8601String();
    if (this.highlight != null) {
      json[r'highlight'] = this.highlight;
    } else {
      json[r'highlight'] = null;
    }
    if (this.laser != null) {
      json[r'laser'] = this.laser;
    } else {
      json[r'laser'] = null;
    }
    json[r'prayer'] = this.prayer;
    json[r'proposals_count'] = this.proposalsCount;
    json[r'queues'] = this.queues;
    json[r'telemetry'] = this.telemetry;
    json[r'tz_offset_minutes'] = this.tzOffsetMinutes;
    return json;
  }

  /// Returns a new [HorizonDashboardResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HorizonDashboardResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HorizonDashboardResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HorizonDashboardResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HorizonDashboardResponse(
        calendar: CalendarTimelineResponse.fromJson(json[r'calendar'])!,
        connectors: WorkspaceDto.listFromJson(json[r'connectors']),
        date: mapDateTime(json, r'date', r'')!,
        generatedAt: mapDateTime(json, r'generated_at', r'')!,
        highlight: HighlightDto.fromJson(json[r'highlight']),
        laser: LaserSessionDto.fromJson(json[r'laser']),
        prayer: PrayerSummaryResponse.fromJson(json[r'prayer'])!,
        proposalsCount: mapValueOfType<int>(json, r'proposals_count')!,
        queues: HorizonQueuesDto.fromJson(json[r'queues'])!,
        telemetry: FocusBreakdownDto.fromJson(json[r'telemetry'])!,
        tzOffsetMinutes: mapValueOfType<int>(json, r'tz_offset_minutes')!,
      );
    }
    return null;
  }

  static List<HorizonDashboardResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HorizonDashboardResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HorizonDashboardResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HorizonDashboardResponse> mapFromJson(dynamic json) {
    final map = <String, HorizonDashboardResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HorizonDashboardResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HorizonDashboardResponse-objects as value to a dart map
  static Map<String, List<HorizonDashboardResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HorizonDashboardResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HorizonDashboardResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'calendar',
    'connectors',
    'date',
    'generated_at',
    'prayer',
    'proposals_count',
    'queues',
    'telemetry',
    'tz_offset_minutes',
  };
}
