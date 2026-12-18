//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TelemetryTimelineResponse {
  /// Returns a new [TelemetryTimelineResponse] instance.
  TelemetryTimelineResponse({
    this.blocks = const [],
    required this.date,
    required this.totalSec,
  });

  /// Stored activity blocks ordered by start.
  List<TelemetryBlockDto> blocks;

  /// The resolved calendar day (`YYYY-MM-DD`).
  DateTime date;

  /// Sum of block durations in seconds.
  int totalSec;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TelemetryTimelineResponse &&
          _deepEquality.equals(other.blocks, blocks) &&
          other.date == date &&
          other.totalSec == totalSec;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (blocks.hashCode) + (date.hashCode) + (totalSec.hashCode);

  @override
  String toString() =>
      'TelemetryTimelineResponse[blocks=$blocks, date=$date, totalSec=$totalSec]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'blocks'] = this.blocks;
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    json[r'total_sec'] = this.totalSec;
    return json;
  }

  /// Returns a new [TelemetryTimelineResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TelemetryTimelineResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TelemetryTimelineResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TelemetryTimelineResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TelemetryTimelineResponse(
        blocks: TelemetryBlockDto.listFromJson(json[r'blocks']),
        date: mapDateTime(json, r'date', r'')!,
        totalSec: mapValueOfType<int>(json, r'total_sec')!,
      );
    }
    return null;
  }

  static List<TelemetryTimelineResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TelemetryTimelineResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TelemetryTimelineResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TelemetryTimelineResponse> mapFromJson(dynamic json) {
    final map = <String, TelemetryTimelineResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TelemetryTimelineResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TelemetryTimelineResponse-objects as value to a dart map
  static Map<String, List<TelemetryTimelineResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TelemetryTimelineResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TelemetryTimelineResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'blocks',
    'date',
    'total_sec',
  };
}
