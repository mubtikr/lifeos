//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerSummaryEntryDto {
  /// Returns a new [PrayerSummaryEntryDto] instance.
  PrayerSummaryEntryDto({
    this.lastLoggedDate,
    this.latestStatus,
    required this.missed,
    required this.performed,
    required this.prayerName,
  });

  /// Most recent day with a log for this prayer, when any.
  DateTime? lastLoggedDate;

  /// Latest state logged for this prayer, when any.
  String? latestStatus;

  /// Distinct days logged as missed.
  ///
  /// Minimum value: 0
  int missed;

  /// Distinct days logged as performed.
  ///
  /// Minimum value: 0
  int performed;

  /// fajr | dhuhr | asr | maghrib | isha.
  String prayerName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerSummaryEntryDto &&
          other.lastLoggedDate == lastLoggedDate &&
          other.latestStatus == latestStatus &&
          other.missed == missed &&
          other.performed == performed &&
          other.prayerName == prayerName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (lastLoggedDate == null ? 0 : lastLoggedDate!.hashCode) +
      (latestStatus == null ? 0 : latestStatus!.hashCode) +
      (missed.hashCode) +
      (performed.hashCode) +
      (prayerName.hashCode);

  @override
  String toString() =>
      'PrayerSummaryEntryDto[lastLoggedDate=$lastLoggedDate, latestStatus=$latestStatus, missed=$missed, performed=$performed, prayerName=$prayerName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.lastLoggedDate != null) {
      json[r'last_logged_date'] =
          _dateFormatter.format(this.lastLoggedDate!.toUtc());
    } else {
      json[r'last_logged_date'] = null;
    }
    if (this.latestStatus != null) {
      json[r'latest_status'] = this.latestStatus;
    } else {
      json[r'latest_status'] = null;
    }
    json[r'missed'] = this.missed;
    json[r'performed'] = this.performed;
    json[r'prayer_name'] = this.prayerName;
    return json;
  }

  /// Returns a new [PrayerSummaryEntryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerSummaryEntryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerSummaryEntryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerSummaryEntryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerSummaryEntryDto(
        lastLoggedDate: mapDateTime(json, r'last_logged_date', r''),
        latestStatus: mapValueOfType<String>(json, r'latest_status'),
        missed: mapValueOfType<int>(json, r'missed')!,
        performed: mapValueOfType<int>(json, r'performed')!,
        prayerName: mapValueOfType<String>(json, r'prayer_name')!,
      );
    }
    return null;
  }

  static List<PrayerSummaryEntryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerSummaryEntryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerSummaryEntryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerSummaryEntryDto> mapFromJson(dynamic json) {
    final map = <String, PrayerSummaryEntryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerSummaryEntryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerSummaryEntryDto-objects as value to a dart map
  static Map<String, List<PrayerSummaryEntryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerSummaryEntryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerSummaryEntryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'missed',
    'performed',
    'prayer_name',
  };
}
