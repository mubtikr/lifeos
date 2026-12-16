//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BedtimeFajrCorrelationDto {
  /// Returns a new [BedtimeFajrCorrelationDto] instance.
  BedtimeFajrCorrelationDto({
    required this.fajrMissedOnLateDays,
    required this.fajrMissedOtherDays,
    this.fajrMissedRateOnLateDays,
    this.fajrMissedRateOtherDays,
    required this.lateBedtimeDays,
    required this.pairedDays,
  });

  /// Fajr misses on those late-bedtime mornings.
  ///
  /// Minimum value: 0
  int fajrMissedOnLateDays;

  /// Fajr misses on other mornings.
  ///
  /// Minimum value: 0
  int fajrMissedOtherDays;

  /// Miss rate (%) on late-bedtime mornings, exact decimal string.
  String? fajrMissedRateOnLateDays;

  /// Miss rate (%) on other mornings, exact decimal string.
  String? fajrMissedRateOtherDays;

  /// Paired mornings with a bedtime after 01:00.
  ///
  /// Minimum value: 0
  int lateBedtimeDays;

  /// Mornings with both bedtime and Fajr data.
  ///
  /// Minimum value: 0
  int pairedDays;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BedtimeFajrCorrelationDto &&
          other.fajrMissedOnLateDays == fajrMissedOnLateDays &&
          other.fajrMissedOtherDays == fajrMissedOtherDays &&
          other.fajrMissedRateOnLateDays == fajrMissedRateOnLateDays &&
          other.fajrMissedRateOtherDays == fajrMissedRateOtherDays &&
          other.lateBedtimeDays == lateBedtimeDays &&
          other.pairedDays == pairedDays;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (fajrMissedOnLateDays.hashCode) +
      (fajrMissedOtherDays.hashCode) +
      (fajrMissedRateOnLateDays == null
          ? 0
          : fajrMissedRateOnLateDays!.hashCode) +
      (fajrMissedRateOtherDays == null
          ? 0
          : fajrMissedRateOtherDays!.hashCode) +
      (lateBedtimeDays.hashCode) +
      (pairedDays.hashCode);

  @override
  String toString() =>
      'BedtimeFajrCorrelationDto[fajrMissedOnLateDays=$fajrMissedOnLateDays, fajrMissedOtherDays=$fajrMissedOtherDays, fajrMissedRateOnLateDays=$fajrMissedRateOnLateDays, fajrMissedRateOtherDays=$fajrMissedRateOtherDays, lateBedtimeDays=$lateBedtimeDays, pairedDays=$pairedDays]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'fajr_missed_on_late_days'] = this.fajrMissedOnLateDays;
    json[r'fajr_missed_other_days'] = this.fajrMissedOtherDays;
    if (this.fajrMissedRateOnLateDays != null) {
      json[r'fajr_missed_rate_on_late_days'] = this.fajrMissedRateOnLateDays;
    } else {
      json[r'fajr_missed_rate_on_late_days'] = null;
    }
    if (this.fajrMissedRateOtherDays != null) {
      json[r'fajr_missed_rate_other_days'] = this.fajrMissedRateOtherDays;
    } else {
      json[r'fajr_missed_rate_other_days'] = null;
    }
    json[r'late_bedtime_days'] = this.lateBedtimeDays;
    json[r'paired_days'] = this.pairedDays;
    return json;
  }

  /// Returns a new [BedtimeFajrCorrelationDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BedtimeFajrCorrelationDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BedtimeFajrCorrelationDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BedtimeFajrCorrelationDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BedtimeFajrCorrelationDto(
        fajrMissedOnLateDays:
            mapValueOfType<int>(json, r'fajr_missed_on_late_days')!,
        fajrMissedOtherDays:
            mapValueOfType<int>(json, r'fajr_missed_other_days')!,
        fajrMissedRateOnLateDays:
            mapValueOfType<String>(json, r'fajr_missed_rate_on_late_days'),
        fajrMissedRateOtherDays:
            mapValueOfType<String>(json, r'fajr_missed_rate_other_days'),
        lateBedtimeDays: mapValueOfType<int>(json, r'late_bedtime_days')!,
        pairedDays: mapValueOfType<int>(json, r'paired_days')!,
      );
    }
    return null;
  }

  static List<BedtimeFajrCorrelationDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BedtimeFajrCorrelationDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BedtimeFajrCorrelationDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BedtimeFajrCorrelationDto> mapFromJson(dynamic json) {
    final map = <String, BedtimeFajrCorrelationDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BedtimeFajrCorrelationDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BedtimeFajrCorrelationDto-objects as value to a dart map
  static Map<String, List<BedtimeFajrCorrelationDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BedtimeFajrCorrelationDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BedtimeFajrCorrelationDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'fajr_missed_on_late_days',
    'fajr_missed_other_days',
    'late_bedtime_days',
    'paired_days',
  };
}
