//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PairStartResponse {
  /// Returns a new [PairStartResponse] instance.
  PairStartResponse({
    required this.code,
    required this.expiresIn,
  });

  /// Six-digit pairing code.
  String code;

  /// Code lifetime in seconds.
  ///
  /// Minimum value: 0
  int expiresIn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PairStartResponse &&
          other.code == code &&
          other.expiresIn == expiresIn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) + (expiresIn.hashCode);

  @override
  String toString() => 'PairStartResponse[code=$code, expiresIn=$expiresIn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'expires_in'] = this.expiresIn;
    return json;
  }

  /// Returns a new [PairStartResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PairStartResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PairStartResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PairStartResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PairStartResponse(
        code: mapValueOfType<String>(json, r'code')!,
        expiresIn: mapValueOfType<int>(json, r'expires_in')!,
      );
    }
    return null;
  }

  static List<PairStartResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PairStartResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PairStartResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PairStartResponse> mapFromJson(dynamic json) {
    final map = <String, PairStartResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PairStartResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PairStartResponse-objects as value to a dart map
  static Map<String, List<PairStartResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PairStartResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PairStartResponse.listFromJson(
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
    'expires_in',
  };
}
