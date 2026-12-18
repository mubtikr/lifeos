//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateCoachThreadRequest {
  /// Returns a new [CreateCoachThreadRequest] instance.
  CreateCoachThreadRequest({
    this.contextPillar,
    this.title,
  });

  /// Optional pillar context.
  String? contextPillar;

  /// Optional thread title.
  String? title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateCoachThreadRequest &&
          other.contextPillar == contextPillar &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (contextPillar == null ? 0 : contextPillar!.hashCode) +
      (title == null ? 0 : title!.hashCode);

  @override
  String toString() =>
      'CreateCoachThreadRequest[contextPillar=$contextPillar, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.contextPillar != null) {
      json[r'context_pillar'] = this.contextPillar;
    } else {
      json[r'context_pillar'] = null;
    }
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    return json;
  }

  /// Returns a new [CreateCoachThreadRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateCoachThreadRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateCoachThreadRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateCoachThreadRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateCoachThreadRequest(
        contextPillar: mapValueOfType<String>(json, r'context_pillar'),
        title: mapValueOfType<String>(json, r'title'),
      );
    }
    return null;
  }

  static List<CreateCoachThreadRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateCoachThreadRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateCoachThreadRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateCoachThreadRequest> mapFromJson(dynamic json) {
    final map = <String, CreateCoachThreadRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateCoachThreadRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateCoachThreadRequest-objects as value to a dart map
  static Map<String, List<CreateCoachThreadRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateCoachThreadRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateCoachThreadRequest.listFromJson(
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
