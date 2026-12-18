//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuthorizeUrlResponse {
  /// Returns a new [AuthorizeUrlResponse] instance.
  AuthorizeUrlResponse({
    required this.expiresAt,
    required this.state,
    required this.url,
  });

  /// Instant after which the state token is rejected (10-minute TTL).
  DateTime expiresAt;

  /// Single-use CSRF state token echoed back on the callback.
  String state;

  /// Google consent URL to open in the client.
  String url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthorizeUrlResponse &&
          other.expiresAt == expiresAt &&
          other.state == state &&
          other.url == url;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (expiresAt.hashCode) + (state.hashCode) + (url.hashCode);

  @override
  String toString() =>
      'AuthorizeUrlResponse[expiresAt=$expiresAt, state=$state, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'expires_at'] = this.expiresAt.toUtc().toIso8601String();
    json[r'state'] = this.state;
    json[r'url'] = this.url;
    return json;
  }

  /// Returns a new [AuthorizeUrlResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AuthorizeUrlResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AuthorizeUrlResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AuthorizeUrlResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AuthorizeUrlResponse(
        expiresAt: mapDateTime(json, r'expires_at', r'')!,
        state: mapValueOfType<String>(json, r'state')!,
        url: mapValueOfType<String>(json, r'url')!,
      );
    }
    return null;
  }

  static List<AuthorizeUrlResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AuthorizeUrlResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AuthorizeUrlResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AuthorizeUrlResponse> mapFromJson(dynamic json) {
    final map = <String, AuthorizeUrlResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AuthorizeUrlResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AuthorizeUrlResponse-objects as value to a dart map
  static Map<String, List<AuthorizeUrlResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AuthorizeUrlResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AuthorizeUrlResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'expires_at',
    'state',
    'url',
  };
}
