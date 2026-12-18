//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SanctuaryPolicyDto {
  /// Returns a new [SanctuaryPolicyDto] instance.
  SanctuaryPolicyDto({
    this.prayerWindows = const [],
    this.privateRooms = const [],
    this.sleepWindow,
    this.utcOffsetMinutes,
  });

  /// Five daily prayer mute windows.
  List<ClockWindowDto> prayerWindows;

  /// Private room names.
  List<String> privateRooms;

  /// Optional sleep-hours window.
  ClockWindowDto? sleepWindow;

  /// Local UTC offset in minutes (e.g. `120` for Cairo).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? utcOffsetMinutes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SanctuaryPolicyDto &&
          _deepEquality.equals(other.prayerWindows, prayerWindows) &&
          _deepEquality.equals(other.privateRooms, privateRooms) &&
          other.sleepWindow == sleepWindow &&
          other.utcOffsetMinutes == utcOffsetMinutes;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (prayerWindows.hashCode) +
      (privateRooms.hashCode) +
      (sleepWindow == null ? 0 : sleepWindow!.hashCode) +
      (utcOffsetMinutes == null ? 0 : utcOffsetMinutes!.hashCode);

  @override
  String toString() =>
      'SanctuaryPolicyDto[prayerWindows=$prayerWindows, privateRooms=$privateRooms, sleepWindow=$sleepWindow, utcOffsetMinutes=$utcOffsetMinutes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'prayer_windows'] = this.prayerWindows;
    json[r'private_rooms'] = this.privateRooms;
    if (this.sleepWindow != null) {
      json[r'sleep_window'] = this.sleepWindow;
    } else {
      json[r'sleep_window'] = null;
    }
    if (this.utcOffsetMinutes != null) {
      json[r'utc_offset_minutes'] = this.utcOffsetMinutes;
    } else {
      json[r'utc_offset_minutes'] = null;
    }
    return json;
  }

  /// Returns a new [SanctuaryPolicyDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SanctuaryPolicyDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SanctuaryPolicyDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SanctuaryPolicyDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SanctuaryPolicyDto(
        prayerWindows: ClockWindowDto.listFromJson(json[r'prayer_windows']),
        privateRooms: json[r'private_rooms'] is Iterable
            ? (json[r'private_rooms'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        sleepWindow: ClockWindowDto.fromJson(json[r'sleep_window']),
        utcOffsetMinutes: mapValueOfType<int>(json, r'utc_offset_minutes'),
      );
    }
    return null;
  }

  static List<SanctuaryPolicyDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SanctuaryPolicyDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SanctuaryPolicyDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SanctuaryPolicyDto> mapFromJson(dynamic json) {
    final map = <String, SanctuaryPolicyDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SanctuaryPolicyDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SanctuaryPolicyDto-objects as value to a dart map
  static Map<String, List<SanctuaryPolicyDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SanctuaryPolicyDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SanctuaryPolicyDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{};
}
