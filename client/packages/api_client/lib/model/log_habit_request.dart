//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LogHabitRequest {
  /// Returns a new [LogHabitRequest] instance.
  LogHabitRequest({
    required this.clientEventId,
    required this.date,
    required this.status,
  });

  /// Producer-generated idempotency key (`client_event_id`).
  String clientEventId;

  /// ISO date `YYYY-MM-DD` being logged.
  String date;

  /// `done` | `skipped` | `grace`.
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LogHabitRequest &&
          other.clientEventId == clientEventId &&
          other.date == date &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clientEventId.hashCode) + (date.hashCode) + (status.hashCode);

  @override
  String toString() =>
      'LogHabitRequest[clientEventId=$clientEventId, date=$date, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'client_event_id'] = this.clientEventId;
    json[r'date'] = this.date;
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [LogHabitRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LogHabitRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LogHabitRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LogHabitRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LogHabitRequest(
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        date: mapValueOfType<String>(json, r'date')!,
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<LogHabitRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LogHabitRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LogHabitRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LogHabitRequest> mapFromJson(dynamic json) {
    final map = <String, LogHabitRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LogHabitRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LogHabitRequest-objects as value to a dart map
  static Map<String, List<LogHabitRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LogHabitRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LogHabitRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'client_event_id',
    'date',
    'status',
  };
}
