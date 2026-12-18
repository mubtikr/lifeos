//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BiometricSeriesResponse {
  /// Returns a new [BiometricSeriesResponse] instance.
  BiometricSeriesResponse({
    required this.bucket,
    required this.from,
    required this.metric,
    this.points = const [],
    required this.timezone,
    required this.to,
    required this.unit,
  });

  /// Aggregation bucket (`day`).
  String bucket;

  /// First local day.
  DateTime from;

  /// Requested metric alias.
  String metric;

  /// Ordered points.
  List<BiometricPointDto> points;

  /// Timezone used for local-day grouping.
  String timezone;

  /// Last local day.
  DateTime to;

  /// Canonical unit.
  String unit;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BiometricSeriesResponse &&
          other.bucket == bucket &&
          other.from == from &&
          other.metric == metric &&
          _deepEquality.equals(other.points, points) &&
          other.timezone == timezone &&
          other.to == to &&
          other.unit == unit;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (bucket.hashCode) +
      (from.hashCode) +
      (metric.hashCode) +
      (points.hashCode) +
      (timezone.hashCode) +
      (to.hashCode) +
      (unit.hashCode);

  @override
  String toString() =>
      'BiometricSeriesResponse[bucket=$bucket, from=$from, metric=$metric, points=$points, timezone=$timezone, to=$to, unit=$unit]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'bucket'] = this.bucket;
    json[r'from'] = _dateFormatter.format(this.from.toUtc());
    json[r'metric'] = this.metric;
    json[r'points'] = this.points;
    json[r'timezone'] = this.timezone;
    json[r'to'] = _dateFormatter.format(this.to.toUtc());
    json[r'unit'] = this.unit;
    return json;
  }

  /// Returns a new [BiometricSeriesResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BiometricSeriesResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BiometricSeriesResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BiometricSeriesResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BiometricSeriesResponse(
        bucket: mapValueOfType<String>(json, r'bucket')!,
        from: mapDateTime(json, r'from', r'')!,
        metric: mapValueOfType<String>(json, r'metric')!,
        points: BiometricPointDto.listFromJson(json[r'points']),
        timezone: mapValueOfType<String>(json, r'timezone')!,
        to: mapDateTime(json, r'to', r'')!,
        unit: mapValueOfType<String>(json, r'unit')!,
      );
    }
    return null;
  }

  static List<BiometricSeriesResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BiometricSeriesResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BiometricSeriesResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BiometricSeriesResponse> mapFromJson(dynamic json) {
    final map = <String, BiometricSeriesResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BiometricSeriesResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BiometricSeriesResponse-objects as value to a dart map
  static Map<String, List<BiometricSeriesResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BiometricSeriesResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BiometricSeriesResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'bucket',
    'from',
    'metric',
    'points',
    'timezone',
    'to',
    'unit',
  };
}
