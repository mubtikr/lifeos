//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerSlotDto {
  /// Returns a new [PrayerSlotDto] instance.
  PrayerSlotDto({
    this.log,
    this.loggedAt,
    required this.prayerName,
    this.status,
  });

  /// Full stored row, when logged.
  PrayerLogDto? log;

  /// Log creation instant, when logged.
  DateTime? loggedAt;

  /// fajr | dhuhr | asr | maghrib | isha.
  String prayerName;

  /// Logged status, when logged.
  String? status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerSlotDto &&
          other.log == log &&
          other.loggedAt == loggedAt &&
          other.prayerName == prayerName &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (log == null ? 0 : log!.hashCode) +
      (loggedAt == null ? 0 : loggedAt!.hashCode) +
      (prayerName.hashCode) +
      (status == null ? 0 : status!.hashCode);

  @override
  String toString() =>
      'PrayerSlotDto[log=$log, loggedAt=$loggedAt, prayerName=$prayerName, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.log != null) {
      json[r'log'] = this.log;
    } else {
      json[r'log'] = null;
    }
    if (this.loggedAt != null) {
      json[r'logged_at'] = this.loggedAt!.toUtc().toIso8601String();
    } else {
      json[r'logged_at'] = null;
    }
    json[r'prayer_name'] = this.prayerName;
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    return json;
  }

  /// Returns a new [PrayerSlotDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerSlotDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerSlotDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerSlotDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerSlotDto(
        log: PrayerLogDto.fromJson(json[r'log']),
        loggedAt: mapDateTime(json, r'logged_at', r''),
        prayerName: mapValueOfType<String>(json, r'prayer_name')!,
        status: mapValueOfType<String>(json, r'status'),
      );
    }
    return null;
  }

  static List<PrayerSlotDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerSlotDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerSlotDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerSlotDto> mapFromJson(dynamic json) {
    final map = <String, PrayerSlotDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerSlotDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerSlotDto-objects as value to a dart map
  static Map<String, List<PrayerSlotDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerSlotDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerSlotDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'prayer_name',
  };
}
