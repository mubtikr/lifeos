//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PairRequestRequest {
  /// Returns a new [PairRequestRequest] instance.
  PairRequestRequest({
    required this.attestationSecret,
    required this.deviceName,
    required this.platform,
  });

  /// Client-generated secret only the Mac holds; binds the WS socket.
  String attestationSecret;

  /// Human-readable Mac name shown on the phone's confirm sheet.
  String deviceName;

  /// Must be `macos`: only the desktop companion starts a session.
  String platform;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PairRequestRequest &&
          other.attestationSecret == attestationSecret &&
          other.deviceName == deviceName &&
          other.platform == platform;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (attestationSecret.hashCode) +
      (deviceName.hashCode) +
      (platform.hashCode);

  @override
  String toString() =>
      'PairRequestRequest[attestationSecret=$attestationSecret, deviceName=$deviceName, platform=$platform]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'attestation_secret'] = this.attestationSecret;
    json[r'device_name'] = this.deviceName;
    json[r'platform'] = this.platform;
    return json;
  }

  /// Returns a new [PairRequestRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PairRequestRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PairRequestRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PairRequestRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PairRequestRequest(
        attestationSecret: mapValueOfType<String>(json, r'attestation_secret')!,
        deviceName: mapValueOfType<String>(json, r'device_name')!,
        platform: mapValueOfType<String>(json, r'platform')!,
      );
    }
    return null;
  }

  static List<PairRequestRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PairRequestRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PairRequestRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PairRequestRequest> mapFromJson(dynamic json) {
    final map = <String, PairRequestRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PairRequestRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PairRequestRequest-objects as value to a dart map
  static Map<String, List<PairRequestRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PairRequestRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PairRequestRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'attestation_secret',
    'device_name',
    'platform',
  };
}
