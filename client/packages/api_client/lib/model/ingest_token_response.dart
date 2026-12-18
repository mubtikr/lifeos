//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IngestTokenResponse {
  /// Returns a new [IngestTokenResponse] instance.
  IngestTokenResponse({
    required this.createdAt,
    required this.id,
    this.label,
    required this.token,
    required this.tokenPrefix,
  });

  /// Creation instant.
  DateTime createdAt;

  /// Token primary key.
  String id;

  /// Optional label.
  String? label;

  /// Secret token value, shown exactly once.
  String token;

  /// Non-secret token prefix.
  String tokenPrefix;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IngestTokenResponse &&
          other.createdAt == createdAt &&
          other.id == id &&
          other.label == label &&
          other.token == token &&
          other.tokenPrefix == tokenPrefix;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (id.hashCode) +
      (label == null ? 0 : label!.hashCode) +
      (token.hashCode) +
      (tokenPrefix.hashCode);

  @override
  String toString() =>
      'IngestTokenResponse[createdAt=$createdAt, id=$id, label=$label, token=$token, tokenPrefix=$tokenPrefix]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'id'] = this.id;
    if (this.label != null) {
      json[r'label'] = this.label;
    } else {
      json[r'label'] = null;
    }
    json[r'token'] = this.token;
    json[r'token_prefix'] = this.tokenPrefix;
    return json;
  }

  /// Returns a new [IngestTokenResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IngestTokenResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "IngestTokenResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "IngestTokenResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return IngestTokenResponse(
        createdAt: mapDateTime(json, r'created_at', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        label: mapValueOfType<String>(json, r'label'),
        token: mapValueOfType<String>(json, r'token')!,
        tokenPrefix: mapValueOfType<String>(json, r'token_prefix')!,
      );
    }
    return null;
  }

  static List<IngestTokenResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IngestTokenResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IngestTokenResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IngestTokenResponse> mapFromJson(dynamic json) {
    final map = <String, IngestTokenResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IngestTokenResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IngestTokenResponse-objects as value to a dart map
  static Map<String, List<IngestTokenResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IngestTokenResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IngestTokenResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'created_at',
    'id',
    'token',
    'token_prefix',
  };
}
