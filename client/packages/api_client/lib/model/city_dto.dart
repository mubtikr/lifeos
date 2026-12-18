//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CityDto {
  /// Returns a new [CityDto] instance.
  CityDto({
    required this.country,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    required this.method,
    required this.name,
    required this.nameAr,
    required this.timezone,
  });

  /// Country name.
  String country;

  /// ISO 3166-1 alpha-2 country code.
  String countryCode;

  /// Latitude in decimal degrees.
  double latitude;

  /// Longitude in decimal degrees.
  double longitude;

  /// Default calculation method key.
  String method;

  /// English display name.
  String name;

  /// Arabic display name.
  String nameAr;

  /// IANA timezone name.
  String timezone;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CityDto &&
          other.country == country &&
          other.countryCode == countryCode &&
          other.latitude == latitude &&
          other.longitude == longitude &&
          other.method == method &&
          other.name == name &&
          other.nameAr == nameAr &&
          other.timezone == timezone;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (country.hashCode) +
      (countryCode.hashCode) +
      (latitude.hashCode) +
      (longitude.hashCode) +
      (method.hashCode) +
      (name.hashCode) +
      (nameAr.hashCode) +
      (timezone.hashCode);

  @override
  String toString() =>
      'CityDto[country=$country, countryCode=$countryCode, latitude=$latitude, longitude=$longitude, method=$method, name=$name, nameAr=$nameAr, timezone=$timezone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'country'] = this.country;
    json[r'country_code'] = this.countryCode;
    json[r'latitude'] = this.latitude;
    json[r'longitude'] = this.longitude;
    json[r'method'] = this.method;
    json[r'name'] = this.name;
    json[r'name_ar'] = this.nameAr;
    json[r'timezone'] = this.timezone;
    return json;
  }

  /// Returns a new [CityDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CityDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CityDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CityDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CityDto(
        country: mapValueOfType<String>(json, r'country')!,
        countryCode: mapValueOfType<String>(json, r'country_code')!,
        latitude: mapValueOfType<double>(json, r'latitude')!,
        longitude: mapValueOfType<double>(json, r'longitude')!,
        method: mapValueOfType<String>(json, r'method')!,
        name: mapValueOfType<String>(json, r'name')!,
        nameAr: mapValueOfType<String>(json, r'name_ar')!,
        timezone: mapValueOfType<String>(json, r'timezone')!,
      );
    }
    return null;
  }

  static List<CityDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CityDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CityDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CityDto> mapFromJson(dynamic json) {
    final map = <String, CityDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CityDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CityDto-objects as value to a dart map
  static Map<String, List<CityDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CityDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CityDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'country',
    'country_code',
    'latitude',
    'longitude',
    'method',
    'name',
    'name_ar',
    'timezone',
  };
}
