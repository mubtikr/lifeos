//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReadinessComponentDto {
  /// Returns a new [ReadinessComponentDto] instance.
  ReadinessComponentDto({
    required this.contribution,
    required this.kind,
    required this.score,
    required this.weightPct,
  });

  /// Weighted contribution to the final score.
  double contribution;

  /// Component kind.
  String kind;

  /// Component score 0–100.
  ///
  /// Minimum value: 0
  int score;

  /// Weight percentage in the active mode.
  ///
  /// Minimum value: 0
  int weightPct;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadinessComponentDto &&
          other.contribution == contribution &&
          other.kind == kind &&
          other.score == score &&
          other.weightPct == weightPct;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (contribution.hashCode) +
      (kind.hashCode) +
      (score.hashCode) +
      (weightPct.hashCode);

  @override
  String toString() =>
      'ReadinessComponentDto[contribution=$contribution, kind=$kind, score=$score, weightPct=$weightPct]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'contribution'] = this.contribution;
    json[r'kind'] = this.kind;
    json[r'score'] = this.score;
    json[r'weight_pct'] = this.weightPct;
    return json;
  }

  /// Returns a new [ReadinessComponentDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReadinessComponentDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ReadinessComponentDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ReadinessComponentDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ReadinessComponentDto(
        contribution: mapValueOfType<double>(json, r'contribution')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        score: mapValueOfType<int>(json, r'score')!,
        weightPct: mapValueOfType<int>(json, r'weight_pct')!,
      );
    }
    return null;
  }

  static List<ReadinessComponentDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ReadinessComponentDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReadinessComponentDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReadinessComponentDto> mapFromJson(dynamic json) {
    final map = <String, ReadinessComponentDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReadinessComponentDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReadinessComponentDto-objects as value to a dart map
  static Map<String, List<ReadinessComponentDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ReadinessComponentDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReadinessComponentDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'contribution',
    'kind',
    'score',
    'weight_pct',
  };
}
