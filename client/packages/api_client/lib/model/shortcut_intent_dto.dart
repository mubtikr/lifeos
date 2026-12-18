//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ShortcutIntentDto {
  /// Returns a new [ShortcutIntentDto] instance.
  ShortcutIntentDto({
    required this.name,
    required this.parameters,
  });

  /// Intent name.
  String name;

  /// Parameter bindings.
  ShortcutIntentParametersDto parameters;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShortcutIntentDto &&
          other.name == name &&
          other.parameters == parameters;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) + (parameters.hashCode);

  @override
  String toString() => 'ShortcutIntentDto[name=$name, parameters=$parameters]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    json[r'parameters'] = this.parameters;
    return json;
  }

  /// Returns a new [ShortcutIntentDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ShortcutIntentDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ShortcutIntentDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ShortcutIntentDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ShortcutIntentDto(
        name: mapValueOfType<String>(json, r'name')!,
        parameters: ShortcutIntentParametersDto.fromJson(json[r'parameters'])!,
      );
    }
    return null;
  }

  static List<ShortcutIntentDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ShortcutIntentDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ShortcutIntentDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ShortcutIntentDto> mapFromJson(dynamic json) {
    final map = <String, ShortcutIntentDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ShortcutIntentDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ShortcutIntentDto-objects as value to a dart map
  static Map<String, List<ShortcutIntentDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ShortcutIntentDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ShortcutIntentDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'parameters',
  };
}
