//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HorizonQueuesDto {
  /// Returns a new [HorizonQueuesDto] instance.
  HorizonQueuesDto({
    required this.pendingTriage,
  });

  /// Finance transactions waiting for 1-tap triage (`pending_review`).
  ///
  /// Minimum value: 0
  int pendingTriage;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HorizonQueuesDto && other.pendingTriage == pendingTriage;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (pendingTriage.hashCode);

  @override
  String toString() => 'HorizonQueuesDto[pendingTriage=$pendingTriage]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'pending_triage'] = this.pendingTriage;
    return json;
  }

  /// Returns a new [HorizonQueuesDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HorizonQueuesDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HorizonQueuesDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HorizonQueuesDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HorizonQueuesDto(
        pendingTriage: mapValueOfType<int>(json, r'pending_triage')!,
      );
    }
    return null;
  }

  static List<HorizonQueuesDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HorizonQueuesDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HorizonQueuesDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HorizonQueuesDto> mapFromJson(dynamic json) {
    final map = <String, HorizonQueuesDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HorizonQueuesDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HorizonQueuesDto-objects as value to a dart map
  static Map<String, List<HorizonQueuesDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HorizonQueuesDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HorizonQueuesDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'pending_triage',
  };
}
