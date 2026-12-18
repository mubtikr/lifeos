//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerTimesResponse {
  /// Returns a new [PrayerTimesResponse] instance.
  PrayerTimesResponse({
    required this.asr,
    required this.asrAt,
    required this.date,
    required this.dhuhr,
    required this.dhuhrAt,
    required this.fajr,
    required this.fajrAt,
    required this.isJumuah,
    required this.isRamadan,
    required this.isha,
    required this.ishaAt,
    required this.maghrib,
    required this.maghribAt,
    required this.method,
    required this.sunrise,
    required this.sunriseAt,
    this.timezone,
    required this.utcOffsetSeconds,
  });

  /// Asr minutes from local midnight.
  ///
  /// Minimum value: 0
  int asr;

  /// Asr instant (RFC 3339 UTC).
  String asrAt;

  /// Requested local day.
  DateTime date;

  /// Dhuhr minutes from local midnight.
  ///
  /// Minimum value: 0
  int dhuhr;

  /// Dhuhr instant (RFC 3339 UTC).
  String dhuhrAt;

  /// Fajr minutes from local midnight.
  ///
  /// Minimum value: 0
  int fajr;

  /// Fajr instant (RFC 3339 UTC).
  String fajrAt;

  /// True when the day is a Friday (Jumu'ah).
  bool isJumuah;

  /// True when the tabular Hijri month is Ramadan.
  bool isRamadan;

  /// Isha minutes from local midnight.
  ///
  /// Minimum value: 0
  int isha;

  /// Isha instant (RFC 3339 UTC).
  String ishaAt;

  /// Maghrib minutes from local midnight.
  ///
  /// Minimum value: 0
  int maghrib;

  /// Maghrib instant (RFC 3339 UTC).
  String maghribAt;

  /// Applied calculation method slug.
  String method;

  /// Sunrise minutes from local midnight.
  ///
  /// Minimum value: 0
  int sunrise;

  /// Sunrise instant (RFC 3339 UTC).
  String sunriseAt;

  /// IANA timezone, when supplied.
  String? timezone;

  /// Applied UTC offset in seconds for that local day.
  int utcOffsetSeconds;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerTimesResponse &&
          other.asr == asr &&
          other.asrAt == asrAt &&
          other.date == date &&
          other.dhuhr == dhuhr &&
          other.dhuhrAt == dhuhrAt &&
          other.fajr == fajr &&
          other.fajrAt == fajrAt &&
          other.isJumuah == isJumuah &&
          other.isRamadan == isRamadan &&
          other.isha == isha &&
          other.ishaAt == ishaAt &&
          other.maghrib == maghrib &&
          other.maghribAt == maghribAt &&
          other.method == method &&
          other.sunrise == sunrise &&
          other.sunriseAt == sunriseAt &&
          other.timezone == timezone &&
          other.utcOffsetSeconds == utcOffsetSeconds;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (asr.hashCode) +
      (asrAt.hashCode) +
      (date.hashCode) +
      (dhuhr.hashCode) +
      (dhuhrAt.hashCode) +
      (fajr.hashCode) +
      (fajrAt.hashCode) +
      (isJumuah.hashCode) +
      (isRamadan.hashCode) +
      (isha.hashCode) +
      (ishaAt.hashCode) +
      (maghrib.hashCode) +
      (maghribAt.hashCode) +
      (method.hashCode) +
      (sunrise.hashCode) +
      (sunriseAt.hashCode) +
      (timezone == null ? 0 : timezone!.hashCode) +
      (utcOffsetSeconds.hashCode);

  @override
  String toString() =>
      'PrayerTimesResponse[asr=$asr, asrAt=$asrAt, date=$date, dhuhr=$dhuhr, dhuhrAt=$dhuhrAt, fajr=$fajr, fajrAt=$fajrAt, isJumuah=$isJumuah, isRamadan=$isRamadan, isha=$isha, ishaAt=$ishaAt, maghrib=$maghrib, maghribAt=$maghribAt, method=$method, sunrise=$sunrise, sunriseAt=$sunriseAt, timezone=$timezone, utcOffsetSeconds=$utcOffsetSeconds]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'asr'] = this.asr;
    json[r'asr_at'] = this.asrAt;
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    json[r'dhuhr'] = this.dhuhr;
    json[r'dhuhr_at'] = this.dhuhrAt;
    json[r'fajr'] = this.fajr;
    json[r'fajr_at'] = this.fajrAt;
    json[r'is_jumuah'] = this.isJumuah;
    json[r'is_ramadan'] = this.isRamadan;
    json[r'isha'] = this.isha;
    json[r'isha_at'] = this.ishaAt;
    json[r'maghrib'] = this.maghrib;
    json[r'maghrib_at'] = this.maghribAt;
    json[r'method'] = this.method;
    json[r'sunrise'] = this.sunrise;
    json[r'sunrise_at'] = this.sunriseAt;
    if (this.timezone != null) {
      json[r'timezone'] = this.timezone;
    } else {
      json[r'timezone'] = null;
    }
    json[r'utc_offset_seconds'] = this.utcOffsetSeconds;
    return json;
  }

  /// Returns a new [PrayerTimesResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerTimesResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerTimesResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerTimesResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerTimesResponse(
        asr: mapValueOfType<int>(json, r'asr')!,
        asrAt: mapValueOfType<String>(json, r'asr_at')!,
        date: mapDateTime(json, r'date', r'')!,
        dhuhr: mapValueOfType<int>(json, r'dhuhr')!,
        dhuhrAt: mapValueOfType<String>(json, r'dhuhr_at')!,
        fajr: mapValueOfType<int>(json, r'fajr')!,
        fajrAt: mapValueOfType<String>(json, r'fajr_at')!,
        isJumuah: mapValueOfType<bool>(json, r'is_jumuah')!,
        isRamadan: mapValueOfType<bool>(json, r'is_ramadan')!,
        isha: mapValueOfType<int>(json, r'isha')!,
        ishaAt: mapValueOfType<String>(json, r'isha_at')!,
        maghrib: mapValueOfType<int>(json, r'maghrib')!,
        maghribAt: mapValueOfType<String>(json, r'maghrib_at')!,
        method: mapValueOfType<String>(json, r'method')!,
        sunrise: mapValueOfType<int>(json, r'sunrise')!,
        sunriseAt: mapValueOfType<String>(json, r'sunrise_at')!,
        timezone: mapValueOfType<String>(json, r'timezone'),
        utcOffsetSeconds: mapValueOfType<int>(json, r'utc_offset_seconds')!,
      );
    }
    return null;
  }

  static List<PrayerTimesResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerTimesResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerTimesResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerTimesResponse> mapFromJson(dynamic json) {
    final map = <String, PrayerTimesResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerTimesResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerTimesResponse-objects as value to a dart map
  static Map<String, List<PrayerTimesResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerTimesResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerTimesResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'asr',
    'asr_at',
    'date',
    'dhuhr',
    'dhuhr_at',
    'fajr',
    'fajr_at',
    'is_jumuah',
    'is_ramadan',
    'isha',
    'isha_at',
    'maghrib',
    'maghrib_at',
    'method',
    'sunrise',
    'sunrise_at',
    'utc_offset_seconds',
  };
}
