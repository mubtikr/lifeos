//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerLogDto {
  /// Returns a new [PrayerLogDto] instance.
  PrayerLogDto({
    required this.createdAt,
    required this.date,
    required this.id,
    required this.prayerName,
    required this.status,
  });

  /// Creation instant.
  DateTime createdAt;

  /// Calendar day.
  DateTime date;

  /// Primary key.
  String id;

  /// fajr | dhuhr | asr | maghrib | isha.
  String prayerName;

  /// congregation | ontime | late | missed.
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerLogDto &&
          other.createdAt == createdAt &&
          other.date == date &&
          other.id == id &&
          other.prayerName == prayerName &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (date.hashCode) +
      (id.hashCode) +
      (prayerName.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'PrayerLogDto[createdAt=$createdAt, date=$date, id=$id, prayerName=$prayerName, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    json[r'id'] = this.id;
    json[r'prayer_name'] = this.prayerName;
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [PrayerLogDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerLogDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerLogDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerLogDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerLogDto(
        createdAt: mapDateTime(json, r'created_at', r'')!,
        date: mapDateTime(json, r'date', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        prayerName: mapValueOfType<String>(json, r'prayer_name')!,
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<PrayerLogDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerLogDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerLogDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerLogDto> mapFromJson(dynamic json) {
    final map = <String, PrayerLogDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerLogDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerLogDto-objects as value to a dart map
  static Map<String, List<PrayerLogDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerLogDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerLogDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'created_at',
    'date',
    'id',
    'prayer_name',
    'status',
  };
}
