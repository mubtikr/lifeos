//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerSettingsUpdateRequest {
  /// Returns a new [PrayerSettingsUpdateRequest] instance.
  PrayerSettingsUpdateRequest({
    this.city,
    this.country,
    this.latitude,
    this.locationConsent,
    this.longitude,
    this.method,
    this.timezone,
  });

  /// City display name.
  String? city;

  /// Country display name.
  String? country;

  /// Prayer latitude in decimal degrees.
  double? latitude;

  /// Location consent; defaults to false.
  bool? locationConsent;

  /// Prayer longitude in decimal degrees.
  double? longitude;

  /// Calculation method; defaults to `egyptian`.
  String? method;

  /// IANA timezone; defaults to `Africa/Cairo`.
  String? timezone;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerSettingsUpdateRequest &&
          other.city == city &&
          other.country == country &&
          other.latitude == latitude &&
          other.locationConsent == locationConsent &&
          other.longitude == longitude &&
          other.method == method &&
          other.timezone == timezone;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (city == null ? 0 : city!.hashCode) +
      (country == null ? 0 : country!.hashCode) +
      (latitude == null ? 0 : latitude!.hashCode) +
      (locationConsent == null ? 0 : locationConsent!.hashCode) +
      (longitude == null ? 0 : longitude!.hashCode) +
      (method == null ? 0 : method!.hashCode) +
      (timezone == null ? 0 : timezone!.hashCode);

  @override
  String toString() =>
      'PrayerSettingsUpdateRequest[city=$city, country=$country, latitude=$latitude, locationConsent=$locationConsent, longitude=$longitude, method=$method, timezone=$timezone]';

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
    if (this.locationConsent != null) {
      json[r'location_consent'] = this.locationConsent;
    } else {
      json[r'location_consent'] = null;
    }
    if (this.longitude != null) {
      json[r'longitude'] = this.longitude;
    } else {
      json[r'longitude'] = null;
    }
    if (this.method != null) {
      json[r'method'] = this.method;
    } else {
      json[r'method'] = null;
    }
    if (this.timezone != null) {
      json[r'timezone'] = this.timezone;
    } else {
      json[r'timezone'] = null;
    }
    return json;
  }

  /// Returns a new [PrayerSettingsUpdateRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerSettingsUpdateRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerSettingsUpdateRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerSettingsUpdateRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerSettingsUpdateRequest(
        city: mapValueOfType<String>(json, r'city'),
        country: mapValueOfType<String>(json, r'country'),
        latitude: mapValueOfType<double>(json, r'latitude'),
        locationConsent: mapValueOfType<bool>(json, r'location_consent'),
        longitude: mapValueOfType<double>(json, r'longitude'),
        method: mapValueOfType<String>(json, r'method'),
        timezone: mapValueOfType<String>(json, r'timezone'),
      );
    }
    return null;
  }

  static List<PrayerSettingsUpdateRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerSettingsUpdateRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerSettingsUpdateRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerSettingsUpdateRequest> mapFromJson(dynamic json) {
    final map = <String, PrayerSettingsUpdateRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerSettingsUpdateRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerSettingsUpdateRequest-objects as value to a dart map
  static Map<String, List<PrayerSettingsUpdateRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerSettingsUpdateRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerSettingsUpdateRequest.listFromJson(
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
