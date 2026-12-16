//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GoogleCalendarStatusResponse {
  /// Returns a new [GoogleCalendarStatusResponse] instance.
  GoogleCalendarStatusResponse({
    required this.connected,
  });

  /// Whether encrypted credentials are stored for this user.
  bool connected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GoogleCalendarStatusResponse && other.connected == connected;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (connected.hashCode);

  @override
  String toString() => 'GoogleCalendarStatusResponse[connected=$connected]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'connected'] = this.connected;
    return json;
  }

  /// Returns a new [GoogleCalendarStatusResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GoogleCalendarStatusResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "GoogleCalendarStatusResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "GoogleCalendarStatusResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return GoogleCalendarStatusResponse(
        connected: mapValueOfType<bool>(json, r'connected')!,
      );
    }
    return null;
  }

  static List<GoogleCalendarStatusResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GoogleCalendarStatusResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GoogleCalendarStatusResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GoogleCalendarStatusResponse> mapFromJson(dynamic json) {
    final map = <String, GoogleCalendarStatusResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GoogleCalendarStatusResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GoogleCalendarStatusResponse-objects as value to a dart map
  static Map<String, List<GoogleCalendarStatusResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GoogleCalendarStatusResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GoogleCalendarStatusResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'connected',
  };
}
