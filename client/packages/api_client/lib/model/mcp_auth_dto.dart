//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class McpAuthDto {
  /// Returns a new [McpAuthDto] instance.
  McpAuthDto({
    this.bearerToken,
    this.headers = const [],
  });

  /// Static bearer token (mutually exclusive with OAuth 2.1 tokens).
  String? bearerToken;

  /// Extra static headers.
  List<HeaderPairDto> headers;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is McpAuthDto &&
          other.bearerToken == bearerToken &&
          _deepEquality.equals(other.headers, headers);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (bearerToken == null ? 0 : bearerToken!.hashCode) + (headers.hashCode);

  @override
  String toString() => 'McpAuthDto[bearerToken=$bearerToken, headers=$headers]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.bearerToken != null) {
      json[r'bearer_token'] = this.bearerToken;
    } else {
      json[r'bearer_token'] = null;
    }
    json[r'headers'] = this.headers;
    return json;
  }

  /// Returns a new [McpAuthDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static McpAuthDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "McpAuthDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "McpAuthDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return McpAuthDto(
        bearerToken: mapValueOfType<String>(json, r'bearer_token'),
        headers: HeaderPairDto.listFromJson(json[r'headers']),
      );
    }
    return null;
  }

  static List<McpAuthDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <McpAuthDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = McpAuthDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, McpAuthDto> mapFromJson(dynamic json) {
    final map = <String, McpAuthDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = McpAuthDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of McpAuthDto-objects as value to a dart map
  static Map<String, List<McpAuthDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<McpAuthDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = McpAuthDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{};
}
