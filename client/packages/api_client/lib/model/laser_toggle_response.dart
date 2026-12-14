//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LaserToggleResponse {
  /// Returns a new [LaserToggleResponse] instance.
  LaserToggleResponse({
    required this.active,
    required this.replayed,
    required this.session,
  });

  /// True when a session is now active.
  bool active;

  /// True when the `Idempotency-Key` had already been applied.
  bool replayed;

  /// The session started, paused, or previously written.
  LaserSessionDto session;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LaserToggleResponse &&
          other.active == active &&
          other.replayed == replayed &&
          other.session == session;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active.hashCode) + (replayed.hashCode) + (session.hashCode);

  @override
  String toString() =>
      'LaserToggleResponse[active=$active, replayed=$replayed, session=$session]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active'] = this.active;
    json[r'replayed'] = this.replayed;
    json[r'session'] = this.session;
    return json;
  }

  /// Returns a new [LaserToggleResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LaserToggleResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LaserToggleResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LaserToggleResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LaserToggleResponse(
        active: mapValueOfType<bool>(json, r'active')!,
        replayed: mapValueOfType<bool>(json, r'replayed')!,
        session: LaserSessionDto.fromJson(json[r'session'])!,
      );
    }
    return null;
  }

  static List<LaserToggleResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LaserToggleResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LaserToggleResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LaserToggleResponse> mapFromJson(dynamic json) {
    final map = <String, LaserToggleResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LaserToggleResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LaserToggleResponse-objects as value to a dart map
  static Map<String, List<LaserToggleResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LaserToggleResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LaserToggleResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'active',
    'replayed',
    'session',
  };
}
