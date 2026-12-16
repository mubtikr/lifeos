//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TinyHabitPresetDto {
  /// Returns a new [TinyHabitPresetDto] instance.
  TinyHabitPresetDto({
    required this.anchorEvent,
    required this.key,
    required this.seedAction,
    required this.titleAr,
    required this.titleEn,
  });

  /// Anchor event key.
  String anchorEvent;

  /// Stable preset key.
  String key;

  /// Tiny seed action.
  String seedAction;

  /// Arabic title.
  String titleAr;

  /// English title.
  String titleEn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TinyHabitPresetDto &&
          other.anchorEvent == anchorEvent &&
          other.key == key &&
          other.seedAction == seedAction &&
          other.titleAr == titleAr &&
          other.titleEn == titleEn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (anchorEvent.hashCode) +
      (key.hashCode) +
      (seedAction.hashCode) +
      (titleAr.hashCode) +
      (titleEn.hashCode);

  @override
  String toString() =>
      'TinyHabitPresetDto[anchorEvent=$anchorEvent, key=$key, seedAction=$seedAction, titleAr=$titleAr, titleEn=$titleEn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'anchor_event'] = this.anchorEvent;
    json[r'key'] = this.key;
    json[r'seed_action'] = this.seedAction;
    json[r'title_ar'] = this.titleAr;
    json[r'title_en'] = this.titleEn;
    return json;
  }

  /// Returns a new [TinyHabitPresetDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TinyHabitPresetDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TinyHabitPresetDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TinyHabitPresetDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TinyHabitPresetDto(
        anchorEvent: mapValueOfType<String>(json, r'anchor_event')!,
        key: mapValueOfType<String>(json, r'key')!,
        seedAction: mapValueOfType<String>(json, r'seed_action')!,
        titleAr: mapValueOfType<String>(json, r'title_ar')!,
        titleEn: mapValueOfType<String>(json, r'title_en')!,
      );
    }
    return null;
  }

  static List<TinyHabitPresetDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TinyHabitPresetDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TinyHabitPresetDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TinyHabitPresetDto> mapFromJson(dynamic json) {
    final map = <String, TinyHabitPresetDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TinyHabitPresetDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TinyHabitPresetDto-objects as value to a dart map
  static Map<String, List<TinyHabitPresetDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TinyHabitPresetDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TinyHabitPresetDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'anchor_event',
    'key',
    'seed_action',
    'title_ar',
    'title_en',
  };
}
