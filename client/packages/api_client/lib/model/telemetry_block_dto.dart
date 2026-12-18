//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TelemetryBlockDto {
  /// Returns a new [TelemetryBlockDto] instance.
  TelemetryBlockDto({
    this.appBundleId,
    required this.clientEventId,
    this.deviceId,
    required this.durationSec,
    required this.focusClass,
    this.sanitizedDomain,
    required this.startedAt,
  });

  /// Frontmost application bundle id.
  String? appBundleId;

  /// Client-generated deduplication key.
  String clientEventId;

  /// Originating device id, when known.
  String? deviceId;

  /// Block length in seconds.
  int durationSec;

  /// Focus bucket (`deep_work|work_maintenance|drift|other`).
  String focusClass;

  /// Browser domain with query params stripped.
  String? sanitizedDomain;

  /// Block start (RFC 3339).
  String startedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TelemetryBlockDto &&
          other.appBundleId == appBundleId &&
          other.clientEventId == clientEventId &&
          other.deviceId == deviceId &&
          other.durationSec == durationSec &&
          other.focusClass == focusClass &&
          other.sanitizedDomain == sanitizedDomain &&
          other.startedAt == startedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (appBundleId == null ? 0 : appBundleId!.hashCode) +
      (clientEventId.hashCode) +
      (deviceId == null ? 0 : deviceId!.hashCode) +
      (durationSec.hashCode) +
      (focusClass.hashCode) +
      (sanitizedDomain == null ? 0 : sanitizedDomain!.hashCode) +
      (startedAt.hashCode);

  @override
  String toString() =>
      'TelemetryBlockDto[appBundleId=$appBundleId, clientEventId=$clientEventId, deviceId=$deviceId, durationSec=$durationSec, focusClass=$focusClass, sanitizedDomain=$sanitizedDomain, startedAt=$startedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.appBundleId != null) {
      json[r'app_bundle_id'] = this.appBundleId;
    } else {
      json[r'app_bundle_id'] = null;
    }
    json[r'client_event_id'] = this.clientEventId;
    if (this.deviceId != null) {
      json[r'device_id'] = this.deviceId;
    } else {
      json[r'device_id'] = null;
    }
    json[r'duration_sec'] = this.durationSec;
    json[r'focus_class'] = this.focusClass;
    if (this.sanitizedDomain != null) {
      json[r'sanitized_domain'] = this.sanitizedDomain;
    } else {
      json[r'sanitized_domain'] = null;
    }
    json[r'started_at'] = this.startedAt;
    return json;
  }

  /// Returns a new [TelemetryBlockDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TelemetryBlockDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TelemetryBlockDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TelemetryBlockDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TelemetryBlockDto(
        appBundleId: mapValueOfType<String>(json, r'app_bundle_id'),
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        deviceId: mapValueOfType<String>(json, r'device_id'),
        durationSec: mapValueOfType<int>(json, r'duration_sec')!,
        focusClass: mapValueOfType<String>(json, r'focus_class')!,
        sanitizedDomain: mapValueOfType<String>(json, r'sanitized_domain'),
        startedAt: mapValueOfType<String>(json, r'started_at')!,
      );
    }
    return null;
  }

  static List<TelemetryBlockDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TelemetryBlockDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TelemetryBlockDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TelemetryBlockDto> mapFromJson(dynamic json) {
    final map = <String, TelemetryBlockDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TelemetryBlockDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TelemetryBlockDto-objects as value to a dart map
  static Map<String, List<TelemetryBlockDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TelemetryBlockDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TelemetryBlockDto.listFromJson(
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
    'duration_sec',
    'focus_class',
    'started_at',
  };
}
