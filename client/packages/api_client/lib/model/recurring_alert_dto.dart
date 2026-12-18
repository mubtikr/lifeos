//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecurringAlertDto {
  /// Returns a new [RecurringAlertDto] instance.
  RecurringAlertDto({
    required this.alertOpensAt,
    required this.hoursUntilDue,
    required this.schedule,
  });

  /// RFC 3339 instant the 72h window opened.
  String alertOpensAt;

  /// Whole hours until the charge (negative when overdue).
  int hoursUntilDue;

  /// The schedule entering its 72h window.
  RecurringScheduleDto schedule;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringAlertDto &&
          other.alertOpensAt == alertOpensAt &&
          other.hoursUntilDue == hoursUntilDue &&
          other.schedule == schedule;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (alertOpensAt.hashCode) + (hoursUntilDue.hashCode) + (schedule.hashCode);

  @override
  String toString() =>
      'RecurringAlertDto[alertOpensAt=$alertOpensAt, hoursUntilDue=$hoursUntilDue, schedule=$schedule]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'alert_opens_at'] = this.alertOpensAt;
    json[r'hours_until_due'] = this.hoursUntilDue;
    json[r'schedule'] = this.schedule;
    return json;
  }

  /// Returns a new [RecurringAlertDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecurringAlertDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RecurringAlertDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RecurringAlertDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RecurringAlertDto(
        alertOpensAt: mapValueOfType<String>(json, r'alert_opens_at')!,
        hoursUntilDue: mapValueOfType<int>(json, r'hours_until_due')!,
        schedule: RecurringScheduleDto.fromJson(json[r'schedule'])!,
      );
    }
    return null;
  }

  static List<RecurringAlertDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecurringAlertDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecurringAlertDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecurringAlertDto> mapFromJson(dynamic json) {
    final map = <String, RecurringAlertDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecurringAlertDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecurringAlertDto-objects as value to a dart map
  static Map<String, List<RecurringAlertDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecurringAlertDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecurringAlertDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'alert_opens_at',
    'hours_until_due',
    'schedule',
  };
}
