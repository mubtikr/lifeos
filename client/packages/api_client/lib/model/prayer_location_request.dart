//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerLocationRequest {
  /// Returns a new [PrayerLocationRequest] instance.
  PrayerLocationRequest({
    required this.latitude,
    required this.longitude,
    required this.utcOffsetSeconds,
  });

  /// Latitude in decimal degrees (`[-90, 90]`).
  double latitude;

  /// Longitude in decimal degrees (`[-180, 180]`).
  double longitude;

  /// Fixed civil UTC offset in seconds (Egypt = 7200).
  int utcOffsetSeconds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerLocationRequest &&
          other.latitude == latitude &&
          other.longitude == longitude &&
          other.utcOffsetSeconds == utcOffsetSeconds;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (latitude.hashCode) + (longitude.hashCode) + (utcOffsetSeconds.hashCode);

  @override
  String toString() =>
      'PrayerLocationRequest[latitude=$latitude, longitude=$longitude, utcOffsetSeconds=$utcOffsetSeconds]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'latitude'] = this.latitude;
    json[r'longitude'] = this.longitude;
    json[r'utc_offset_seconds'] = this.utcOffsetSeconds;
    return json;
  }

  /// Returns a new [PrayerLocationRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerLocationRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerLocationRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerLocationRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerLocationRequest(
        latitude: mapValueOfType<double>(json, r'latitude')!,
        longitude: mapValueOfType<double>(json, r'longitude')!,
        utcOffsetSeconds: mapValueOfType<int>(json, r'utc_offset_seconds')!,
      );
    }
    return null;
  }

  static List<PrayerLocationRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerLocationRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerLocationRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerLocationRequest> mapFromJson(dynamic json) {
    final map = <String, PrayerLocationRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerLocationRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerLocationRequest-objects as value to a dart map
  static Map<String, List<PrayerLocationRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerLocationRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerLocationRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'latitude',
    'longitude',
    'utc_offset_seconds',
  };
}
