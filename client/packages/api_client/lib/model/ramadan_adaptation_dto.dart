//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RamadanAdaptationDto {
  /// Returns a new [RamadanAdaptationDto] instance.
  RamadanAdaptationDto({
    required this.adaptedAnchor,
    required this.name,
    required this.note,
    this.originalAnchor,
    required this.regimenId,
  });

  /// Adapted anchor.
  String adaptedAnchor;

  /// Human label.
  String name;

  /// Guidance note.
  String note;

  /// Anchor before adaptation.
  String? originalAnchor;

  /// Regimen being adapted.
  String regimenId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RamadanAdaptationDto &&
          other.adaptedAnchor == adaptedAnchor &&
          other.name == name &&
          other.note == note &&
          other.originalAnchor == originalAnchor &&
          other.regimenId == regimenId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (adaptedAnchor.hashCode) +
      (name.hashCode) +
      (note.hashCode) +
      (originalAnchor == null ? 0 : originalAnchor!.hashCode) +
      (regimenId.hashCode);

  @override
  String toString() =>
      'RamadanAdaptationDto[adaptedAnchor=$adaptedAnchor, name=$name, note=$note, originalAnchor=$originalAnchor, regimenId=$regimenId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'adapted_anchor'] = this.adaptedAnchor;
    json[r'name'] = this.name;
    json[r'note'] = this.note;
    if (this.originalAnchor != null) {
      json[r'original_anchor'] = this.originalAnchor;
    } else {
      json[r'original_anchor'] = null;
    }
    json[r'regimen_id'] = this.regimenId;
    return json;
  }

  /// Returns a new [RamadanAdaptationDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RamadanAdaptationDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RamadanAdaptationDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RamadanAdaptationDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RamadanAdaptationDto(
        adaptedAnchor: mapValueOfType<String>(json, r'adapted_anchor')!,
        name: mapValueOfType<String>(json, r'name')!,
        note: mapValueOfType<String>(json, r'note')!,
        originalAnchor: mapValueOfType<String>(json, r'original_anchor'),
        regimenId: mapValueOfType<String>(json, r'regimen_id')!,
      );
    }
    return null;
  }

  static List<RamadanAdaptationDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RamadanAdaptationDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RamadanAdaptationDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RamadanAdaptationDto> mapFromJson(dynamic json) {
    final map = <String, RamadanAdaptationDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RamadanAdaptationDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RamadanAdaptationDto-objects as value to a dart map
  static Map<String, List<RamadanAdaptationDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RamadanAdaptationDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RamadanAdaptationDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'adapted_anchor',
    'name',
    'note',
    'regimen_id',
  };
}
