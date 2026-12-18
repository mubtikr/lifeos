//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DiscoverClickUpRequest {
  /// Returns a new [DiscoverClickUpRequest] instance.
  DiscoverClickUpRequest({
    required this.apiToken,
  });

  /// ClickUp personal API token (never persisted or returned).
  String apiToken;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiscoverClickUpRequest && other.apiToken == apiToken;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (apiToken.hashCode);

  @override
  String toString() => 'DiscoverClickUpRequest[apiToken=$apiToken]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'api_token'] = this.apiToken;
    return json;
  }

  /// Returns a new [DiscoverClickUpRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DiscoverClickUpRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DiscoverClickUpRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DiscoverClickUpRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DiscoverClickUpRequest(
        apiToken: mapValueOfType<String>(json, r'api_token')!,
      );
    }
    return null;
  }

  static List<DiscoverClickUpRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DiscoverClickUpRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DiscoverClickUpRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DiscoverClickUpRequest> mapFromJson(dynamic json) {
    final map = <String, DiscoverClickUpRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DiscoverClickUpRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DiscoverClickUpRequest-objects as value to a dart map
  static Map<String, List<DiscoverClickUpRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DiscoverClickUpRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DiscoverClickUpRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'api_token',
  };
}
