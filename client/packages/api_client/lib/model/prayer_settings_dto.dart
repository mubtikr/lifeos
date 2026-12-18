//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerSettingsDto {
  /// Returns a new [PrayerSettingsDto] instance.
  PrayerSettingsDto({
    this.city,
    this.country,
    this.latitude,
    required this.locationConsent,
    this.longitude,
    required this.method,
    required this.saved,
    required this.timezone,
    this.updatedAt,
  });

  /// City display name.
  String? city;

  /// Country display name.
  String? country;

  /// Prayer latitude in decimal degrees.
  double? latitude;

  /// Whether the user consented to storing location.
  bool locationConsent;

  /// Prayer longitude in decimal degrees.
  double? longitude;

  /// Calculation method key.
  String method;

  /// False when the defaults are returned because nothing is saved yet.
  bool saved;

  /// IANA timezone.
  String timezone;

  /// Last write instant (RFC 3339), when saved.
  String? updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerSettingsDto &&
          other.city == city &&
          other.country == country &&
          other.latitude == latitude &&
          other.locationConsent == locationConsent &&
          other.longitude == longitude &&
          other.method == method &&
          other.saved == saved &&
          other.timezone == timezone &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (city == null ? 0 : city!.hashCode) +
      (country == null ? 0 : country!.hashCode) +
      (latitude == null ? 0 : latitude!.hashCode) +
      (locationConsent.hashCode) +
      (longitude == null ? 0 : longitude!.hashCode) +
      (method.hashCode) +
      (saved.hashCode) +
      (timezone.hashCode) +
      (updatedAt == null ? 0 : updatedAt!.hashCode);

  @override
  String toString() =>
      'PrayerSettingsDto[city=$city, country=$country, latitude=$latitude, locationConsent=$locationConsent, longitude=$longitude, method=$method, saved=$saved, timezone=$timezone, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.city != null) {
      json[r'city'] = this.city;
    } else {
      json[r'city'] = null;
    }
    if (this.country != null) {
      json[r'country'] = this.country;
    } else {
      json[r'country'] = null;
    }
    if (this.latitude != null) {
      json[r'latitude'] = this.latitude;
    } else {
      json[r'latitude'] = null;
    }
    json[r'location_consent'] = this.locationConsent;
    if (this.longitude != null) {
      json[r'longitude'] = this.longitude;
    } else {
      json[r'longitude'] = null;
    }
    json[r'method'] = this.method;
    json[r'saved'] = this.saved;
    json[r'timezone'] = this.timezone;
    if (this.updatedAt != null) {
      json[r'updated_at'] = this.updatedAt;
    } else {
      json[r'updated_at'] = null;
    }
    return json;
  }

  /// Returns a new [PrayerSettingsDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerSettingsDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerSettingsDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerSettingsDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerSettingsDto(
        city: mapValueOfType<String>(json, r'city'),
        country: mapValueOfType<String>(json, r'country'),
        latitude: mapValueOfType<double>(json, r'latitude'),
        locationConsent: mapValueOfType<bool>(json, r'location_consent')!,
        longitude: mapValueOfType<double>(json, r'longitude'),
        method: mapValueOfType<String>(json, r'method')!,
        saved: mapValueOfType<bool>(json, r'saved')!,
        timezone: mapValueOfType<String>(json, r'timezone')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at'),
      );
    }
    return null;
  }

  static List<PrayerSettingsDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerSettingsDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerSettingsDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerSettingsDto> mapFromJson(dynamic json) {
    final map = <String, PrayerSettingsDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerSettingsDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerSettingsDto-objects as value to a dart map
  static Map<String, List<PrayerSettingsDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerSettingsDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerSettingsDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'location_consent',
    'method',
    'saved',
    'timezone',
  };
}
