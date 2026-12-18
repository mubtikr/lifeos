//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WarRoomDashboardResponse {
  /// Returns a new [WarRoomDashboardResponse] instance.
  WarRoomDashboardResponse({
    this.days = const [],
    required this.generatedAt,
    required this.inspector,
    required this.proposalsPending,
    required this.weekEnd,
    required this.weekStart,
  });

  /// Seven days of telemetry (oldest first).
  List<WarRoomDayDto> days;

  /// Generation instant.
  DateTime generatedAt;

  /// Inspector briefing, latest review, linked notes and ClickUp tasks.
  WarRoomInspectorDto inspector;

  /// Count of pending supervisor schedule proposals.
  ///
  /// Minimum value: 0
  int proposalsPending;

  /// Last calendar day of the seven-day window.
  DateTime weekEnd;

  /// First calendar day of the seven-day window (`week_end - 6d`).
  DateTime weekStart;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WarRoomDashboardResponse &&
          _deepEquality.equals(other.days, days) &&
          other.generatedAt == generatedAt &&
          other.inspector == inspector &&
          other.proposalsPending == proposalsPending &&
          other.weekEnd == weekEnd &&
          other.weekStart == weekStart;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (days.hashCode) +
      (generatedAt.hashCode) +
      (inspector.hashCode) +
      (proposalsPending.hashCode) +
      (weekEnd.hashCode) +
      (weekStart.hashCode);

  @override
  String toString() =>
      'WarRoomDashboardResponse[days=$days, generatedAt=$generatedAt, inspector=$inspector, proposalsPending=$proposalsPending, weekEnd=$weekEnd, weekStart=$weekStart]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'days'] = this.days;
    json[r'generated_at'] = this.generatedAt.toUtc().toIso8601String();
    json[r'inspector'] = this.inspector;
    json[r'proposals_pending'] = this.proposalsPending;
    json[r'week_end'] = _dateFormatter.format(this.weekEnd.toUtc());
    json[r'week_start'] = _dateFormatter.format(this.weekStart.toUtc());
    return json;
  }

  /// Returns a new [WarRoomDashboardResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WarRoomDashboardResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "WarRoomDashboardResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "WarRoomDashboardResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return WarRoomDashboardResponse(
        days: WarRoomDayDto.listFromJson(json[r'days']),
        generatedAt: mapDateTime(json, r'generated_at', r'')!,
        inspector: WarRoomInspectorDto.fromJson(json[r'inspector'])!,
        proposalsPending: mapValueOfType<int>(json, r'proposals_pending')!,
        weekEnd: mapDateTime(json, r'week_end', r'')!,
        weekStart: mapDateTime(json, r'week_start', r'')!,
      );
    }
    return null;
  }

  static List<WarRoomDashboardResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <WarRoomDashboardResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WarRoomDashboardResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WarRoomDashboardResponse> mapFromJson(dynamic json) {
    final map = <String, WarRoomDashboardResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WarRoomDashboardResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WarRoomDashboardResponse-objects as value to a dart map
  static Map<String, List<WarRoomDashboardResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<WarRoomDashboardResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WarRoomDashboardResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'days',
    'generated_at',
    'inspector',
    'proposals_pending',
    'week_end',
    'week_start',
  };
}
