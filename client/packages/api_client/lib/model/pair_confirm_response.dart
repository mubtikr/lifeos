//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PairConfirmResponse {
  /// Returns a new [PairConfirmResponse] instance.
  PairConfirmResponse({
    required this.accessToken,
    required this.deviceId,
    required this.expiresIn,
    required this.refreshToken,
    required this.tokenType,
  });

  /// Access JWT for the paired device.
  String accessToken;

  /// Created device id.
  String deviceId;

  /// Access-token lifetime in seconds.
  int expiresIn;

  /// Rotating refresh secret for the paired device.
  String refreshToken;

  /// Always `Bearer`.
  String tokenType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PairConfirmResponse &&
          other.accessToken == accessToken &&
          other.deviceId == deviceId &&
          other.expiresIn == expiresIn &&
          other.refreshToken == refreshToken &&
          other.tokenType == tokenType;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accessToken.hashCode) +
      (deviceId.hashCode) +
      (expiresIn.hashCode) +
      (refreshToken.hashCode) +
      (tokenType.hashCode);

  @override
  String toString() =>
      'PairConfirmResponse[accessToken=$accessToken, deviceId=$deviceId, expiresIn=$expiresIn, refreshToken=$refreshToken, tokenType=$tokenType]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'access_token'] = this.accessToken;
    json[r'device_id'] = this.deviceId;
    json[r'expires_in'] = this.expiresIn;
    json[r'refresh_token'] = this.refreshToken;
    json[r'token_type'] = this.tokenType;
    return json;
  }

  /// Returns a new [PairConfirmResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PairConfirmResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PairConfirmResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PairConfirmResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PairConfirmResponse(
        accessToken: mapValueOfType<String>(json, r'access_token')!,
        deviceId: mapValueOfType<String>(json, r'device_id')!,
        expiresIn: mapValueOfType<int>(json, r'expires_in')!,
        refreshToken: mapValueOfType<String>(json, r'refresh_token')!,
        tokenType: mapValueOfType<String>(json, r'token_type')!,
      );
    }
    return null;
  }

  static List<PairConfirmResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PairConfirmResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PairConfirmResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PairConfirmResponse> mapFromJson(dynamic json) {
    final map = <String, PairConfirmResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PairConfirmResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PairConfirmResponse-objects as value to a dart map
  static Map<String, List<PairConfirmResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PairConfirmResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PairConfirmResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'access_token',
    'device_id',
    'expires_in',
    'refresh_token',
    'token_type',
  };
}
