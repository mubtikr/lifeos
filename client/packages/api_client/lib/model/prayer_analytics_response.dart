//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerAnalyticsResponse {
  /// Returns a new [PrayerAnalyticsResponse] instance.
  PrayerAnalyticsResponse({
    required this.correlation,
    required this.fajrLoggedDays,
    required this.from,
    this.heatStrip = const [],
    required this.to,
  });

  /// Bedtime vs Fajr rates (observation only — no judgment labels).
  BedtimeFajrCorrelationDto correlation;

  /// Mornings with a Fajr log in the window.
  ///
  /// Minimum value: 0
  int fajrLoggedDays;

  /// First day of the window.
  DateTime from;

  /// Per-day performed/missed counts.
  List<HeatDayDto> heatStrip;

  /// Last day of the window.
  DateTime to;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerAnalyticsResponse &&
          other.correlation == correlation &&
          other.fajrLoggedDays == fajrLoggedDays &&
          other.from == from &&
          _deepEquality.equals(other.heatStrip, heatStrip) &&
          other.to == to;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (correlation.hashCode) +
      (fajrLoggedDays.hashCode) +
      (from.hashCode) +
      (heatStrip.hashCode) +
      (to.hashCode);

  @override
  String toString() =>
      'PrayerAnalyticsResponse[correlation=$correlation, fajrLoggedDays=$fajrLoggedDays, from=$from, heatStrip=$heatStrip, to=$to]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'correlation'] = this.correlation;
    json[r'fajr_logged_days'] = this.fajrLoggedDays;
    json[r'from'] = _dateFormatter.format(this.from.toUtc());
    json[r'heat_strip'] = this.heatStrip;
    json[r'to'] = _dateFormatter.format(this.to.toUtc());
    return json;
  }

  /// Returns a new [PrayerAnalyticsResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerAnalyticsResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerAnalyticsResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerAnalyticsResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerAnalyticsResponse(
        correlation: BedtimeFajrCorrelationDto.fromJson(json[r'correlation'])!,
        fajrLoggedDays: mapValueOfType<int>(json, r'fajr_logged_days')!,
        from: mapDateTime(json, r'from', r'')!,
        heatStrip: HeatDayDto.listFromJson(json[r'heat_strip']),
        to: mapDateTime(json, r'to', r'')!,
      );
    }
    return null;
  }

  static List<PrayerAnalyticsResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerAnalyticsResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerAnalyticsResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerAnalyticsResponse> mapFromJson(dynamic json) {
    final map = <String, PrayerAnalyticsResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerAnalyticsResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerAnalyticsResponse-objects as value to a dart map
  static Map<String, List<PrayerAnalyticsResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerAnalyticsResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerAnalyticsResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'correlation',
    'fajr_logged_days',
    'from',
    'heat_strip',
    'to',
  };
}
