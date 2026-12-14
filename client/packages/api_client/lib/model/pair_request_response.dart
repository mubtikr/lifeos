//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PairRequestResponse {
  /// Returns a new [PairRequestResponse] instance.
  PairRequestResponse({
    required this.code,
    required this.deviceName,
    required this.expiresIn,
    required this.sessionId,
  });

  /// Single-use six-digit fallback code.
  String code;

  /// Echo of the Mac's device name.
  String deviceName;

  /// Session lifetime in seconds.
  ///
  /// Minimum value: 0
  int expiresIn;

  /// Session id carried in the QR alongside the code.
  String sessionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PairRequestResponse &&
          other.code == code &&
          other.deviceName == deviceName &&
          other.expiresIn == expiresIn &&
          other.sessionId == sessionId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (deviceName.hashCode) +
      (expiresIn.hashCode) +
      (sessionId.hashCode);

  @override
  String toString() =>
      'PairRequestResponse[code=$code, deviceName=$deviceName, expiresIn=$expiresIn, sessionId=$sessionId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'device_name'] = this.deviceName;
    json[r'expires_in'] = this.expiresIn;
    json[r'session_id'] = this.sessionId;
    return json;
  }

  /// Returns a new [PairRequestResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PairRequestResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PairRequestResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PairRequestResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PairRequestResponse(
        code: mapValueOfType<String>(json, r'code')!,
        deviceName: mapValueOfType<String>(json, r'device_name')!,
        expiresIn: mapValueOfType<int>(json, r'expires_in')!,
        sessionId: mapValueOfType<String>(json, r'session_id')!,
      );
    }
    return null;
  }

  static List<PairRequestResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PairRequestResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PairRequestResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PairRequestResponse> mapFromJson(dynamic json) {
    final map = <String, PairRequestResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PairRequestResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PairRequestResponse-objects as value to a dart map
  static Map<String, List<PairRequestResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PairRequestResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PairRequestResponse.listFromJson(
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
    'device_name',
    'expires_in',
    'session_id',
  };
}
