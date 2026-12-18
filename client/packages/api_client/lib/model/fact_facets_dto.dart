//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FactFacetsDto {
  /// Returns a new [FactFacetsDto] instance.
  FactFacetsDto({
    this.modalities = const {},
    this.pillars = const {},
  });

  /// Live fact count per provenance modality.
  Map<String, int> modalities;

  /// Live fact count per pillar key.
  Map<String, int> pillars;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FactFacetsDto &&
          _deepEquality.equals(other.modalities, modalities) &&
          _deepEquality.equals(other.pillars, pillars);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (modalities.hashCode) + (pillars.hashCode);

  @override
  String toString() =>
      'FactFacetsDto[modalities=$modalities, pillars=$pillars]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'modalities'] = this.modalities;
    json[r'pillars'] = this.pillars;
    return json;
  }

  /// Returns a new [FactFacetsDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FactFacetsDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FactFacetsDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FactFacetsDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FactFacetsDto(
        modalities: mapCastOfType<String, int>(json, r'modalities')!,
        pillars: mapCastOfType<String, int>(json, r'pillars')!,
      );
    }
    return null;
  }

  static List<FactFacetsDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FactFacetsDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FactFacetsDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FactFacetsDto> mapFromJson(dynamic json) {
    final map = <String, FactFacetsDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FactFacetsDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FactFacetsDto-objects as value to a dart map
  static Map<String, List<FactFacetsDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FactFacetsDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FactFacetsDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'modalities',
    'pillars',
  };
}
