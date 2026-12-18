//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LaserSessionsResponse {
  /// Returns a new [LaserSessionsResponse] instance.
  LaserSessionsResponse({
    this.active,
    required this.from,
    this.sessions = const [],
    required this.to,
  });

  /// The currently active session, when one exists.
  LaserSessionDto? active;

  /// First local calendar day of the range.
  DateTime from;

  /// Sessions started inside the range, newest first.
  List<LaserSessionDto> sessions;

  /// Last local calendar day of the range.
  DateTime to;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LaserSessionsResponse &&
          other.active == active &&
          other.from == from &&
          _deepEquality.equals(other.sessions, sessions) &&
          other.to == to;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active == null ? 0 : active!.hashCode) +
      (from.hashCode) +
      (sessions.hashCode) +
      (to.hashCode);

  @override
  String toString() =>
      'LaserSessionsResponse[active=$active, from=$from, sessions=$sessions, to=$to]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.active != null) {
      json[r'active'] = this.active;
    } else {
      json[r'active'] = null;
    }
    json[r'from'] = _dateFormatter.format(this.from.toUtc());
    json[r'sessions'] = this.sessions;
    json[r'to'] = _dateFormatter.format(this.to.toUtc());
    return json;
  }

  /// Returns a new [LaserSessionsResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LaserSessionsResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LaserSessionsResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LaserSessionsResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LaserSessionsResponse(
        active: LaserSessionDto.fromJson(json[r'active']),
        from: mapDateTime(json, r'from', r'')!,
        sessions: LaserSessionDto.listFromJson(json[r'sessions']),
        to: mapDateTime(json, r'to', r'')!,
      );
    }
    return null;
  }

  static List<LaserSessionsResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LaserSessionsResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LaserSessionsResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LaserSessionsResponse> mapFromJson(dynamic json) {
    final map = <String, LaserSessionsResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LaserSessionsResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LaserSessionsResponse-objects as value to a dart map
  static Map<String, List<LaserSessionsResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LaserSessionsResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LaserSessionsResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from',
    'sessions',
    'to',
  };
}
