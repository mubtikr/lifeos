//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OAuthExchangeRequest {
  /// Returns a new [OAuthExchangeRequest] instance.
  OAuthExchangeRequest({
    required this.code,
    required this.codeVerifier,
    required this.redirectUri,
  });

  /// Authorization code from the callback.
  String code;

  /// PKCE code verifier from the start response.
  String codeVerifier;

  /// Same redirect URI used at start.
  String redirectUri;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OAuthExchangeRequest &&
          other.code == code &&
          other.codeVerifier == codeVerifier &&
          other.redirectUri == redirectUri;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) + (codeVerifier.hashCode) + (redirectUri.hashCode);

  @override
  String toString() =>
      'OAuthExchangeRequest[code=$code, codeVerifier=$codeVerifier, redirectUri=$redirectUri]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'code_verifier'] = this.codeVerifier;
    json[r'redirect_uri'] = this.redirectUri;
    return json;
  }

  /// Returns a new [OAuthExchangeRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OAuthExchangeRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "OAuthExchangeRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "OAuthExchangeRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return OAuthExchangeRequest(
        code: mapValueOfType<String>(json, r'code')!,
        codeVerifier: mapValueOfType<String>(json, r'code_verifier')!,
        redirectUri: mapValueOfType<String>(json, r'redirect_uri')!,
      );
    }
    return null;
  }

  static List<OAuthExchangeRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OAuthExchangeRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OAuthExchangeRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OAuthExchangeRequest> mapFromJson(dynamic json) {
    final map = <String, OAuthExchangeRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OAuthExchangeRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OAuthExchangeRequest-objects as value to a dart map
  static Map<String, List<OAuthExchangeRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OAuthExchangeRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OAuthExchangeRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'code_verifier',
    'redirect_uri',
  };
}
