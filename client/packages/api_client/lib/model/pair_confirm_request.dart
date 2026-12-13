//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PairConfirmRequest {
  /// Returns a new [PairConfirmRequest] instance.
  PairConfirmRequest({
    required this.code,
    required this.platform,
  });

  /// Six-digit pairing code from the signed-in device.
  String code;

  /// `ios`, `macos` or `android`.
  String platform;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PairConfirmRequest &&
          other.code == code &&
          other.platform == platform;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) + (platform.hashCode);

  @override
  String toString() => 'PairConfirmRequest[code=$code, platform=$platform]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'platform'] = this.platform;
    return json;
  }

  /// Returns a new [PairConfirmRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PairConfirmRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PairConfirmRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PairConfirmRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PairConfirmRequest(
        code: mapValueOfType<String>(json, r'code')!,
        platform: mapValueOfType<String>(json, r'platform')!,
      );
    }
    return null;
  }

  static List<PairConfirmRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PairConfirmRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PairConfirmRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PairConfirmRequest> mapFromJson(dynamic json) {
    final map = <String, PairConfirmRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PairConfirmRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PairConfirmRequest-objects as value to a dart map
  static Map<String, List<PairConfirmRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PairConfirmRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PairConfirmRequest.listFromJson(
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
    'platform',
  };
}
