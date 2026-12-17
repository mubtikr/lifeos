//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OAuthStartResponse {
  /// Returns a new [OAuthStartResponse] instance.
  OAuthStartResponse({
    required this.authorizeUrl,
    required this.codeVerifier,
    required this.state,
  });

  /// Authorization URL to open in the browser.
  String authorizeUrl;

  /// PKCE code verifier (kept by the native client).
  String codeVerifier;

  /// OAuth state value (kept by the native client).
  String state;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OAuthStartResponse &&
          other.authorizeUrl == authorizeUrl &&
          other.codeVerifier == codeVerifier &&
          other.state == state;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (authorizeUrl.hashCode) + (codeVerifier.hashCode) + (state.hashCode);

  @override
  String toString() =>
      'OAuthStartResponse[authorizeUrl=$authorizeUrl, codeVerifier=$codeVerifier, state=$state]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'authorize_url'] = this.authorizeUrl;
    json[r'code_verifier'] = this.codeVerifier;
    json[r'state'] = this.state;
    return json;
  }

  /// Returns a new [OAuthStartResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OAuthStartResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "OAuthStartResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "OAuthStartResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return OAuthStartResponse(
        authorizeUrl: mapValueOfType<String>(json, r'authorize_url')!,
        codeVerifier: mapValueOfType<String>(json, r'code_verifier')!,
        state: mapValueOfType<String>(json, r'state')!,
      );
    }
    return null;
  }

  static List<OAuthStartResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OAuthStartResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OAuthStartResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OAuthStartResponse> mapFromJson(dynamic json) {
    final map = <String, OAuthStartResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OAuthStartResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OAuthStartResponse-objects as value to a dart map
  static Map<String, List<OAuthStartResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OAuthStartResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OAuthStartResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'authorize_url',
    'code_verifier',
    'state',
  };
}
