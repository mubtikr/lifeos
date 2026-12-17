//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvokeToolRequest {
  /// Returns a new [InvokeToolRequest] instance.
  InvokeToolRequest({
    this.arguments,
    required this.tool,
  });

  /// JSON arguments.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  Object? arguments;

  /// Tool name.
  String tool;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvokeToolRequest &&
          other.arguments == arguments &&
          other.tool == tool;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (arguments == null ? 0 : arguments!.hashCode) + (tool.hashCode);

  @override
  String toString() => 'InvokeToolRequest[arguments=$arguments, tool=$tool]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.arguments != null) {
      json[r'arguments'] = this.arguments;
    } else {
      json[r'arguments'] = null;
    }
    json[r'tool'] = this.tool;
    return json;
  }

  /// Returns a new [InvokeToolRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvokeToolRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "InvokeToolRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "InvokeToolRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return InvokeToolRequest(
        arguments: mapValueOfType<Object>(json, r'arguments'),
        tool: mapValueOfType<String>(json, r'tool')!,
      );
    }
    return null;
  }

  static List<InvokeToolRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InvokeToolRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvokeToolRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvokeToolRequest> mapFromJson(dynamic json) {
    final map = <String, InvokeToolRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvokeToolRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvokeToolRequest-objects as value to a dart map
  static Map<String, List<InvokeToolRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InvokeToolRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvokeToolRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tool',
  };
}
