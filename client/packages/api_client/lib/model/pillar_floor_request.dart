//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PillarFloorRequest {
  /// Returns a new [PillarFloorRequest] instance.
  PillarFloorRequest({
    required this.pillarKey,
    required this.weeklyFloorHours,
  });

  /// The pillar key.
  String pillarKey;

  /// Weekly floor hours, decimal string.
  String weeklyFloorHours;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PillarFloorRequest &&
          other.pillarKey == pillarKey &&
          other.weeklyFloorHours == weeklyFloorHours;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (pillarKey.hashCode) + (weeklyFloorHours.hashCode);

  @override
  String toString() =>
      'PillarFloorRequest[pillarKey=$pillarKey, weeklyFloorHours=$weeklyFloorHours]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'pillar_key'] = this.pillarKey;
    json[r'weekly_floor_hours'] = this.weeklyFloorHours;
    return json;
  }

  /// Returns a new [PillarFloorRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PillarFloorRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PillarFloorRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PillarFloorRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PillarFloorRequest(
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        weeklyFloorHours: mapValueOfType<String>(json, r'weekly_floor_hours')!,
      );
    }
    return null;
  }

  static List<PillarFloorRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PillarFloorRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PillarFloorRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PillarFloorRequest> mapFromJson(dynamic json) {
    final map = <String, PillarFloorRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PillarFloorRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PillarFloorRequest-objects as value to a dart map
  static Map<String, List<PillarFloorRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PillarFloorRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PillarFloorRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'pillar_key',
    'weekly_floor_hours',
  };
}
