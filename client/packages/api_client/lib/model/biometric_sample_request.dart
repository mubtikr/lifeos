//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BiometricSampleRequest {
  /// Returns a new [BiometricSampleRequest] instance.
  BiometricSampleRequest({
    required this.clientEventId,
    required this.metricType,
    required this.recordedAt,
    this.source_,
    this.unit,
    required this.value,
  });

  /// Producer-generated dedup key (HealthKit UUID or ring event id).
  String clientEventId;

  /// `resting_heart_rate` | `hrv_rmssd` | `sleep_stage_deep` | … .
  String metricType;

  /// ISO-8601 instant of the measurement.
  DateTime recordedAt;

  /// Producing platform / device.
  String? source_;

  /// Optional unit; the canonical unit applies when omitted.
  String? unit;

  /// Measured magnitude in `unit`.
  double value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BiometricSampleRequest &&
          other.clientEventId == clientEventId &&
          other.metricType == metricType &&
          other.recordedAt == recordedAt &&
          other.source_ == source_ &&
          other.unit == unit &&
          other.value == value;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clientEventId.hashCode) +
      (metricType.hashCode) +
      (recordedAt.hashCode) +
      (source_ == null ? 0 : source_!.hashCode) +
      (unit == null ? 0 : unit!.hashCode) +
      (value.hashCode);

  @override
  String toString() =>
      'BiometricSampleRequest[clientEventId=$clientEventId, metricType=$metricType, recordedAt=$recordedAt, source_=$source_, unit=$unit, value=$value]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'client_event_id'] = this.clientEventId;
    json[r'metric_type'] = this.metricType;
    json[r'recorded_at'] = this.recordedAt.toUtc().toIso8601String();
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    if (this.unit != null) {
      json[r'unit'] = this.unit;
    } else {
      json[r'unit'] = null;
    }
    json[r'value'] = this.value;
    return json;
  }

  /// Returns a new [BiometricSampleRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BiometricSampleRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BiometricSampleRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BiometricSampleRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BiometricSampleRequest(
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        metricType: mapValueOfType<String>(json, r'metric_type')!,
        recordedAt: mapDateTime(json, r'recorded_at', r'')!,
        source_: mapValueOfType<String>(json, r'source'),
        unit: mapValueOfType<String>(json, r'unit'),
        value: mapValueOfType<double>(json, r'value')!,
      );
    }
    return null;
  }

  static List<BiometricSampleRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BiometricSampleRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BiometricSampleRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BiometricSampleRequest> mapFromJson(dynamic json) {
    final map = <String, BiometricSampleRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BiometricSampleRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BiometricSampleRequest-objects as value to a dart map
  static Map<String, List<BiometricSampleRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BiometricSampleRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BiometricSampleRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'client_event_id',
    'metric_type',
    'recorded_at',
    'value',
  };
}
