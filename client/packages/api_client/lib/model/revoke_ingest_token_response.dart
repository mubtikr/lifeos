//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RevokeIngestTokenResponse {
  /// Returns a new [RevokeIngestTokenResponse] instance.
  RevokeIngestTokenResponse({
    required this.connected,
    required this.revoked,
  });

  /// Always false after revocation.
  bool connected;

  /// Number of active tokens revoked.
  ///
  /// Minimum value: 0
  int revoked;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RevokeIngestTokenResponse &&
          other.connected == connected &&
          other.revoked == revoked;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (connected.hashCode) + (revoked.hashCode);

  @override
  String toString() =>
      'RevokeIngestTokenResponse[connected=$connected, revoked=$revoked]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'connected'] = this.connected;
    json[r'revoked'] = this.revoked;
    return json;
  }

  /// Returns a new [RevokeIngestTokenResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RevokeIngestTokenResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RevokeIngestTokenResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RevokeIngestTokenResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RevokeIngestTokenResponse(
        connected: mapValueOfType<bool>(json, r'connected')!,
        revoked: mapValueOfType<int>(json, r'revoked')!,
      );
    }
    return null;
  }

  static List<RevokeIngestTokenResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RevokeIngestTokenResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RevokeIngestTokenResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RevokeIngestTokenResponse> mapFromJson(dynamic json) {
    final map = <String, RevokeIngestTokenResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RevokeIngestTokenResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RevokeIngestTokenResponse-objects as value to a dart map
  static Map<String, List<RevokeIngestTokenResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RevokeIngestTokenResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RevokeIngestTokenResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'connected',
    'revoked',
  };
}
