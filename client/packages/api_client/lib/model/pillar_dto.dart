//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PillarDto {
  /// Returns a new [PillarDto] instance.
  PillarDto({
    this.currentFloorStatus,
    required this.id,
    required this.pillarKey,
    required this.weeklyFloorHours,
  });

  /// Floor status; owned by the Priority Engine (TASK-403).
  String? currentFloorStatus;

  /// Primary key.
  String id;

  /// The pillar key.
  String pillarKey;

  /// Weekly floor hours, decimal string.
  String weeklyFloorHours;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PillarDto &&
          other.currentFloorStatus == currentFloorStatus &&
          other.id == id &&
          other.pillarKey == pillarKey &&
          other.weeklyFloorHours == weeklyFloorHours;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (currentFloorStatus == null ? 0 : currentFloorStatus!.hashCode) +
      (id.hashCode) +
      (pillarKey.hashCode) +
      (weeklyFloorHours.hashCode);

  @override
  String toString() =>
      'PillarDto[currentFloorStatus=$currentFloorStatus, id=$id, pillarKey=$pillarKey, weeklyFloorHours=$weeklyFloorHours]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.currentFloorStatus != null) {
      json[r'current_floor_status'] = this.currentFloorStatus;
    } else {
      json[r'current_floor_status'] = null;
    }
    json[r'id'] = this.id;
    json[r'pillar_key'] = this.pillarKey;
    json[r'weekly_floor_hours'] = this.weeklyFloorHours;
    return json;
  }

  /// Returns a new [PillarDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PillarDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PillarDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PillarDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PillarDto(
        currentFloorStatus:
            mapValueOfType<String>(json, r'current_floor_status'),
        id: mapValueOfType<String>(json, r'id')!,
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        weeklyFloorHours: mapValueOfType<String>(json, r'weekly_floor_hours')!,
      );
    }
    return null;
  }

  static List<PillarDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PillarDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PillarDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PillarDto> mapFromJson(dynamic json) {
    final map = <String, PillarDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PillarDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PillarDto-objects as value to a dart map
  static Map<String, List<PillarDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PillarDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PillarDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'pillar_key',
    'weekly_floor_hours',
  };
}
