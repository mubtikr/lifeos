//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TodayAnchorDto {
  /// Returns a new [TodayAnchorDto] instance.
  TodayAnchorDto({
    this.energyRating,
    this.focusRating,
    required this.id,
    required this.sentence,
  });

  /// Optional 1..=5 energy rating.
  int? energyRating;

  /// Optional 1..=5 focus rating.
  int? focusRating;

  /// Anchor id.
  String id;

  /// One-sentence memory.
  String sentence;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TodayAnchorDto &&
          other.energyRating == energyRating &&
          other.focusRating == focusRating &&
          other.id == id &&
          other.sentence == sentence;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (energyRating == null ? 0 : energyRating!.hashCode) +
      (focusRating == null ? 0 : focusRating!.hashCode) +
      (id.hashCode) +
      (sentence.hashCode);

  @override
  String toString() =>
      'TodayAnchorDto[energyRating=$energyRating, focusRating=$focusRating, id=$id, sentence=$sentence]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.energyRating != null) {
      json[r'energy_rating'] = this.energyRating;
    } else {
      json[r'energy_rating'] = null;
    }
    if (this.focusRating != null) {
      json[r'focus_rating'] = this.focusRating;
    } else {
      json[r'focus_rating'] = null;
    }
    json[r'id'] = this.id;
    json[r'sentence'] = this.sentence;
    return json;
  }

  /// Returns a new [TodayAnchorDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TodayAnchorDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TodayAnchorDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TodayAnchorDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TodayAnchorDto(
        energyRating: mapValueOfType<int>(json, r'energy_rating'),
        focusRating: mapValueOfType<int>(json, r'focus_rating'),
        id: mapValueOfType<String>(json, r'id')!,
        sentence: mapValueOfType<String>(json, r'sentence')!,
      );
    }
    return null;
  }

  static List<TodayAnchorDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TodayAnchorDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TodayAnchorDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TodayAnchorDto> mapFromJson(dynamic json) {
    final map = <String, TodayAnchorDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TodayAnchorDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TodayAnchorDto-objects as value to a dart map
  static Map<String, List<TodayAnchorDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TodayAnchorDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TodayAnchorDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'sentence',
  };
}
