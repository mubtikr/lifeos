//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TodayHabitDto {
  /// Returns a new [TodayHabitDto] instance.
  TodayHabitDto({
    required this.doneToday,
    required this.habitId,
    required this.momentumScore,
    required this.pillarKey,
    required this.title,
  });

  /// True when logged `done` for the requested date.
  bool doneToday;

  /// Habit id.
  String habitId;

  /// Momentum score (two-decimal string).
  String momentumScore;

  /// Owning pillar key.
  String pillarKey;

  /// Habit title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TodayHabitDto &&
          other.doneToday == doneToday &&
          other.habitId == habitId &&
          other.momentumScore == momentumScore &&
          other.pillarKey == pillarKey &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (doneToday.hashCode) +
      (habitId.hashCode) +
      (momentumScore.hashCode) +
      (pillarKey.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'TodayHabitDto[doneToday=$doneToday, habitId=$habitId, momentumScore=$momentumScore, pillarKey=$pillarKey, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'done_today'] = this.doneToday;
    json[r'habit_id'] = this.habitId;
    json[r'momentum_score'] = this.momentumScore;
    json[r'pillar_key'] = this.pillarKey;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [TodayHabitDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TodayHabitDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TodayHabitDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TodayHabitDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TodayHabitDto(
        doneToday: mapValueOfType<bool>(json, r'done_today')!,
        habitId: mapValueOfType<String>(json, r'habit_id')!,
        momentumScore: mapValueOfType<String>(json, r'momentum_score')!,
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<TodayHabitDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TodayHabitDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TodayHabitDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TodayHabitDto> mapFromJson(dynamic json) {
    final map = <String, TodayHabitDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TodayHabitDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TodayHabitDto-objects as value to a dart map
  static Map<String, List<TodayHabitDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TodayHabitDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TodayHabitDto.listFromJson(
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
    'habit_id',
    'momentum_score',
    'pillar_key',
    'title',
  };
}
