//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WeeklyReviewDto {
  /// Returns a new [WeeklyReviewDto] instance.
  WeeklyReviewDto({
    this.cards = const [],
    required this.message,
    required this.weekStart,
  });

  /// Structured inline cards (for example the Weekly Scorecard).
  List<CoachCardDto> cards;

  /// Heavy-tier summary prose.
  String message;

  /// Monday of the reviewed week (`YYYY-MM-DD`).
  String weekStart;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeeklyReviewDto &&
          _deepEquality.equals(other.cards, cards) &&
          other.message == message &&
          other.weekStart == weekStart;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (cards.hashCode) + (message.hashCode) + (weekStart.hashCode);

  @override
  String toString() =>
      'WeeklyReviewDto[cards=$cards, message=$message, weekStart=$weekStart]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'cards'] = this.cards;
    json[r'message'] = this.message;
    json[r'week_start'] = this.weekStart;
    return json;
  }

  /// Returns a new [WeeklyReviewDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WeeklyReviewDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "WeeklyReviewDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "WeeklyReviewDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return WeeklyReviewDto(
        cards: CoachCardDto.listFromJson(json[r'cards']),
        message: mapValueOfType<String>(json, r'message')!,
        weekStart: mapValueOfType<String>(json, r'week_start')!,
      );
    }
    return null;
  }

  static List<WeeklyReviewDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <WeeklyReviewDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WeeklyReviewDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WeeklyReviewDto> mapFromJson(dynamic json) {
    final map = <String, WeeklyReviewDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WeeklyReviewDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WeeklyReviewDto-objects as value to a dart map
  static Map<String, List<WeeklyReviewDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<WeeklyReviewDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WeeklyReviewDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'cards',
    'message',
    'week_start',
  };
}
