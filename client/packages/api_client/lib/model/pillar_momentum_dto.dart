//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PillarMomentumDto {
  /// Returns a new [PillarMomentumDto] instance.
  PillarMomentumDto({
    required this.momentum,
    required this.pillar,
  });

  /// Momentum percentage (`0..100`).
  double momentum;

  /// Pillar key (`deen`, `health`, `finance`, …).
  String pillar;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PillarMomentumDto &&
          other.momentum == momentum &&
          other.pillar == pillar;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (momentum.hashCode) + (pillar.hashCode);

  @override
  String toString() => 'PillarMomentumDto[momentum=$momentum, pillar=$pillar]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'momentum'] = this.momentum;
    json[r'pillar'] = this.pillar;
    return json;
  }

  /// Returns a new [PillarMomentumDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PillarMomentumDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PillarMomentumDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PillarMomentumDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PillarMomentumDto(
        momentum: mapValueOfType<double>(json, r'momentum')!,
        pillar: mapValueOfType<String>(json, r'pillar')!,
      );
    }
    return null;
  }

  static List<PillarMomentumDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PillarMomentumDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PillarMomentumDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PillarMomentumDto> mapFromJson(dynamic json) {
    final map = <String, PillarMomentumDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PillarMomentumDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PillarMomentumDto-objects as value to a dart map
  static Map<String, List<PillarMomentumDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PillarMomentumDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PillarMomentumDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'momentum',
    'pillar',
  };
}
