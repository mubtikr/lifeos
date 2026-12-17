//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class McpToolDto {
  /// Returns a new [McpToolDto] instance.
  McpToolDto({
    required this.description,
    required this.inputSchema,
    required this.name,
    required this.readOnlyHint,
  });

  /// Description.
  String description;

  /// JSON Schema of the arguments.
  Object inputSchema;

  /// Tool name.
  String name;

  /// `readOnlyHint` annotation (false = write tool, approval-gated).
  bool readOnlyHint;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is McpToolDto &&
          other.description == description &&
          other.inputSchema == inputSchema &&
          other.name == name &&
          other.readOnlyHint == readOnlyHint;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (description.hashCode) +
      (inputSchema.hashCode) +
      (name.hashCode) +
      (readOnlyHint.hashCode);

  @override
  String toString() =>
      'McpToolDto[description=$description, inputSchema=$inputSchema, name=$name, readOnlyHint=$readOnlyHint]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'description'] = this.description;
    json[r'input_schema'] = this.inputSchema;
    json[r'name'] = this.name;
    json[r'read_only_hint'] = this.readOnlyHint;
    return json;
  }

  /// Returns a new [McpToolDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static McpToolDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "McpToolDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "McpToolDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return McpToolDto(
        description: mapValueOfType<String>(json, r'description')!,
        inputSchema: mapValueOfType<Object>(json, r'input_schema')!,
        name: mapValueOfType<String>(json, r'name')!,
        readOnlyHint: mapValueOfType<bool>(json, r'read_only_hint')!,
      );
    }
    return null;
  }

  static List<McpToolDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <McpToolDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = McpToolDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, McpToolDto> mapFromJson(dynamic json) {
    final map = <String, McpToolDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = McpToolDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of McpToolDto-objects as value to a dart map
  static Map<String, List<McpToolDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<McpToolDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = McpToolDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'description',
    'input_schema',
    'name',
    'read_only_hint',
  };
}
