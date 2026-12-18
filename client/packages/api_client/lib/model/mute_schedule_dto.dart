//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MuteScheduleDto {
  /// Returns a new [MuteScheduleDto] instance.
  MuteScheduleDto({
    this.days = const [],
    required this.endMinute,
    this.label,
    required this.startMinute,
  });

  /// Weekday numbers (`0=Sunday..6=Saturday`); empty means every day.
  List<int> days;

  /// Exclusive local end minute (`0..1440`).
  ///
  /// Minimum value: 0
  int endMinute;

  /// Human label (\"Work\", \"Sleep\").
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? label;

  /// Inclusive local start minute (`0..1440`).
  ///
  /// Minimum value: 0
  int startMinute;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MuteScheduleDto &&
          _deepEquality.equals(other.days, days) &&
          other.endMinute == endMinute &&
          other.label == label &&
          other.startMinute == startMinute;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (days.hashCode) +
      (endMinute.hashCode) +
      (label == null ? 0 : label!.hashCode) +
      (startMinute.hashCode);

  @override
  String toString() =>
      'MuteScheduleDto[days=$days, endMinute=$endMinute, label=$label, startMinute=$startMinute]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'days'] = this.days;
    json[r'end_minute'] = this.endMinute;
    if (this.label != null) {
      json[r'label'] = this.label;
    } else {
      json[r'label'] = null;
    }
    json[r'start_minute'] = this.startMinute;
    return json;
  }

  /// Returns a new [MuteScheduleDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MuteScheduleDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MuteScheduleDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MuteScheduleDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MuteScheduleDto(
        days: json[r'days'] is Iterable
            ? (json[r'days'] as Iterable).cast<int>().toList(growable: false)
            : const [],
        endMinute: mapValueOfType<int>(json, r'end_minute')!,
        label: mapValueOfType<String>(json, r'label'),
        startMinute: mapValueOfType<int>(json, r'start_minute')!,
      );
    }
    return null;
  }

  static List<MuteScheduleDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MuteScheduleDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MuteScheduleDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MuteScheduleDto> mapFromJson(dynamic json) {
    final map = <String, MuteScheduleDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MuteScheduleDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MuteScheduleDto-objects as value to a dart map
  static Map<String, List<MuteScheduleDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MuteScheduleDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MuteScheduleDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'end_minute',
    'start_minute',
  };
}
