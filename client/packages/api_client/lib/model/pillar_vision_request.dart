//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PillarVisionRequest {
  /// Returns a new [PillarVisionRequest] instance.
  PillarVisionRequest({
    required this.pillar,
    required this.text,
  });

  /// `deen`, `business`, `career`, `health`, `finance`, `family`, `growth`.
  String pillar;

  /// The pillar's ordinary-Tuesday target.
  String text;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PillarVisionRequest &&
          other.pillar == pillar &&
          other.text == text;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (pillar.hashCode) + (text.hashCode);

  @override
  String toString() => 'PillarVisionRequest[pillar=$pillar, text=$text]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'pillar'] = this.pillar;
    json[r'text'] = this.text;
    return json;
  }

  /// Returns a new [PillarVisionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PillarVisionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PillarVisionRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PillarVisionRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PillarVisionRequest(
        pillar: mapValueOfType<String>(json, r'pillar')!,
        text: mapValueOfType<String>(json, r'text')!,
      );
    }
    return null;
  }

  static List<PillarVisionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PillarVisionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PillarVisionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PillarVisionRequest> mapFromJson(dynamic json) {
    final map = <String, PillarVisionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PillarVisionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PillarVisionRequest-objects as value to a dart map
  static Map<String, List<PillarVisionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PillarVisionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PillarVisionRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'pillar',
    'text',
  };
}
