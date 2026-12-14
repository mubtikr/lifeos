//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TelemetrySessionRequest {
  /// Returns a new [TelemetrySessionRequest] instance.
  TelemetrySessionRequest({
    this.appBundleId,
    required this.clientEventId,
    required this.durationSec,
    required this.focusClass,
    this.sanitizedDomain,
    required this.startedAt,
  });

  /// Frontmost application bundle id.
  String? appBundleId;

  /// Client-generated deduplication key (unique per user + `started_at`).
  String clientEventId;

  /// Block length in seconds (1–3600).
  int durationSec;

  /// `deep_work`, `work_maintenance`, `drift` or `other`.
  String focusClass;

  /// Active browser domain/URL sample; query strings are stripped server-side.
  String? sanitizedDomain;

  /// Block start (RFC 3339).
  DateTime startedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TelemetrySessionRequest &&
          other.appBundleId == appBundleId &&
          other.clientEventId == clientEventId &&
          other.durationSec == durationSec &&
          other.focusClass == focusClass &&
          other.sanitizedDomain == sanitizedDomain &&
          other.startedAt == startedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (appBundleId == null ? 0 : appBundleId!.hashCode) +
      (clientEventId.hashCode) +
      (durationSec.hashCode) +
      (focusClass.hashCode) +
      (sanitizedDomain == null ? 0 : sanitizedDomain!.hashCode) +
      (startedAt.hashCode);

  @override
  String toString() =>
      'TelemetrySessionRequest[appBundleId=$appBundleId, clientEventId=$clientEventId, durationSec=$durationSec, focusClass=$focusClass, sanitizedDomain=$sanitizedDomain, startedAt=$startedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.appBundleId != null) {
      json[r'app_bundle_id'] = this.appBundleId;
    } else {
      json[r'app_bundle_id'] = null;
    }
    json[r'client_event_id'] = this.clientEventId;
    json[r'duration_sec'] = this.durationSec;
    json[r'focus_class'] = this.focusClass;
    if (this.sanitizedDomain != null) {
      json[r'sanitized_domain'] = this.sanitizedDomain;
    } else {
      json[r'sanitized_domain'] = null;
    }
    json[r'started_at'] = this.startedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [TelemetrySessionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TelemetrySessionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TelemetrySessionRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TelemetrySessionRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TelemetrySessionRequest(
        appBundleId: mapValueOfType<String>(json, r'app_bundle_id'),
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        durationSec: mapValueOfType<int>(json, r'duration_sec')!,
        focusClass: mapValueOfType<String>(json, r'focus_class')!,
        sanitizedDomain: mapValueOfType<String>(json, r'sanitized_domain'),
        startedAt: mapDateTime(json, r'started_at', r'')!,
      );
    }
    return null;
  }

  static List<TelemetrySessionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TelemetrySessionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TelemetrySessionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TelemetrySessionRequest> mapFromJson(dynamic json) {
    final map = <String, TelemetrySessionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TelemetrySessionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TelemetrySessionRequest-objects as value to a dart map
  static Map<String, List<TelemetrySessionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TelemetrySessionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TelemetrySessionRequest.listFromJson(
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
