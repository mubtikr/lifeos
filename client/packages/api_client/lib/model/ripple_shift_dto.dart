//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RippleShiftDto {
  /// Returns a new [RippleShiftDto] instance.
  RippleShiftDto({
    required this.name,
    required this.newScheduledFor,
    required this.originalScheduledFor,
    required this.regimenId,
  });

  /// Human label.
  String name;

  /// Safe slot time after the ripple.
  String newScheduledFor;

  /// Slot time before the ripple.
  String originalScheduledFor;

  /// Regimen whose slot moves.
  String regimenId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RippleShiftDto &&
          other.name == name &&
          other.newScheduledFor == newScheduledFor &&
          other.originalScheduledFor == originalScheduledFor &&
          other.regimenId == regimenId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) +
      (newScheduledFor.hashCode) +
      (originalScheduledFor.hashCode) +
      (regimenId.hashCode);

  @override
  String toString() =>
      'RippleShiftDto[name=$name, newScheduledFor=$newScheduledFor, originalScheduledFor=$originalScheduledFor, regimenId=$regimenId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    json[r'new_scheduled_for'] = this.newScheduledFor;
    json[r'original_scheduled_for'] = this.originalScheduledFor;
    json[r'regimen_id'] = this.regimenId;
    return json;
  }

  /// Returns a new [RippleShiftDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RippleShiftDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RippleShiftDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RippleShiftDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RippleShiftDto(
        name: mapValueOfType<String>(json, r'name')!,
        newScheduledFor: mapValueOfType<String>(json, r'new_scheduled_for')!,
        originalScheduledFor:
            mapValueOfType<String>(json, r'original_scheduled_for')!,
        regimenId: mapValueOfType<String>(json, r'regimen_id')!,
      );
    }
    return null;
  }

  static List<RippleShiftDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RippleShiftDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RippleShiftDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RippleShiftDto> mapFromJson(dynamic json) {
    final map = <String, RippleShiftDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RippleShiftDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RippleShiftDto-objects as value to a dart map
  static Map<String, List<RippleShiftDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RippleShiftDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RippleShiftDto.listFromJson(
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
    'new_scheduled_for',
    'original_scheduled_for',
    'regimen_id',
  };
}
