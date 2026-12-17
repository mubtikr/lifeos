//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OAuthExchangeResponse {
  /// Returns a new [OAuthExchangeResponse] instance.
  OAuthExchangeResponse({
    this.expiresAtUnix,
    required this.stored,
  });

  /// Token expiry (unix seconds), when issued.
  int? expiresAtUnix;

  /// True when tokens were encrypted and stored.
  bool stored;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OAuthExchangeResponse &&
          other.expiresAtUnix == expiresAtUnix &&
          other.stored == stored;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (expiresAtUnix == null ? 0 : expiresAtUnix!.hashCode) + (stored.hashCode);

  @override
  String toString() =>
      'OAuthExchangeResponse[expiresAtUnix=$expiresAtUnix, stored=$stored]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.expiresAtUnix != null) {
      json[r'expires_at_unix'] = this.expiresAtUnix;
    } else {
      json[r'expires_at_unix'] = null;
    }
    json[r'stored'] = this.stored;
    return json;
  }

  /// Returns a new [OAuthExchangeResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OAuthExchangeResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "OAuthExchangeResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "OAuthExchangeResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return OAuthExchangeResponse(
        expiresAtUnix: mapValueOfType<int>(json, r'expires_at_unix'),
        stored: mapValueOfType<bool>(json, r'stored')!,
      );
    }
    return null;
  }

  static List<OAuthExchangeResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OAuthExchangeResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OAuthExchangeResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OAuthExchangeResponse> mapFromJson(dynamic json) {
    final map = <String, OAuthExchangeResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OAuthExchangeResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OAuthExchangeResponse-objects as value to a dart map
  static Map<String, List<OAuthExchangeResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OAuthExchangeResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OAuthExchangeResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'stored',
  };
}
