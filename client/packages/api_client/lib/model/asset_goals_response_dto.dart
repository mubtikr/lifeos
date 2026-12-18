//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssetGoalsResponseDto {
  /// Returns a new [AssetGoalsResponseDto] instance.
  AssetGoalsResponseDto({
    this.goals = const [],
  });

  /// Persisted acquisition goals.
  List<AssetGoalDto> goals;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssetGoalsResponseDto &&
          _deepEquality.equals(other.goals, goals);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (goals.hashCode);

  @override
  String toString() => 'AssetGoalsResponseDto[goals=$goals]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'goals'] = this.goals;
    return json;
  }

  /// Returns a new [AssetGoalsResponseDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssetGoalsResponseDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AssetGoalsResponseDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AssetGoalsResponseDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AssetGoalsResponseDto(
        goals: AssetGoalDto.listFromJson(json[r'goals']),
      );
    }
    return null;
  }

  static List<AssetGoalsResponseDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AssetGoalsResponseDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssetGoalsResponseDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssetGoalsResponseDto> mapFromJson(dynamic json) {
    final map = <String, AssetGoalsResponseDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssetGoalsResponseDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssetGoalsResponseDto-objects as value to a dart map
  static Map<String, List<AssetGoalsResponseDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AssetGoalsResponseDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssetGoalsResponseDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'goals',
  };
}
