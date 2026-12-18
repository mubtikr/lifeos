//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HabitsModuleDto {
  /// Returns a new [HabitsModuleDto] instance.
  HabitsModuleDto({
    this.averageMomentum,
    required this.doneToday,
    required this.total,
  });

  /// Mean momentum score (two-decimal string), when any habit exists.
  String? averageMomentum;

  /// Habits completed for the date.
  int doneToday;

  /// Total habits.
  int total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitsModuleDto &&
          other.averageMomentum == averageMomentum &&
          other.doneToday == doneToday &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (averageMomentum == null ? 0 : averageMomentum!.hashCode) +
      (doneToday.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'HabitsModuleDto[averageMomentum=$averageMomentum, doneToday=$doneToday, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.averageMomentum != null) {
      json[r'average_momentum'] = this.averageMomentum;
    } else {
      json[r'average_momentum'] = null;
    }
    json[r'done_today'] = this.doneToday;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [HabitsModuleDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HabitsModuleDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HabitsModuleDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HabitsModuleDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HabitsModuleDto(
        averageMomentum: mapValueOfType<String>(json, r'average_momentum'),
        doneToday: mapValueOfType<int>(json, r'done_today')!,
        total: mapValueOfType<int>(json, r'total')!,
      );
    }
    return null;
  }

  static List<HabitsModuleDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HabitsModuleDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HabitsModuleDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HabitsModuleDto> mapFromJson(dynamic json) {
    final map = <String, HabitsModuleDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HabitsModuleDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HabitsModuleDto-objects as value to a dart map
  static Map<String, List<HabitsModuleDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HabitsModuleDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HabitsModuleDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'done_today',
    'total',
  };
}
