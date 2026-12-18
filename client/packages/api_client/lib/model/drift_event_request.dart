//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DriftEventRequest {
  /// Returns a new [DriftEventRequest] instance.
  DriftEventRequest({
    required this.clientEventId,
    this.domain,
    this.driftMinutes,
    required this.eventType,
    this.occurredAt,
  });

  /// Producer-generated dedup key (unique per user).
  String clientEventId;

  /// Sanitized destination domain.
  String? domain;

  /// Drift minutes reported with the event.
  double? driftMinutes;

  /// `ack|dismiss|closed_tab|returned`.
  String eventType;

  /// When the event happened (RFC 3339); defaults to now.
  DateTime? occurredAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DriftEventRequest &&
          other.clientEventId == clientEventId &&
          other.domain == domain &&
          other.driftMinutes == driftMinutes &&
          other.eventType == eventType &&
          other.occurredAt == occurredAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clientEventId.hashCode) +
      (domain == null ? 0 : domain!.hashCode) +
      (driftMinutes == null ? 0 : driftMinutes!.hashCode) +
      (eventType.hashCode) +
      (occurredAt == null ? 0 : occurredAt!.hashCode);

  @override
  String toString() =>
      'DriftEventRequest[clientEventId=$clientEventId, domain=$domain, driftMinutes=$driftMinutes, eventType=$eventType, occurredAt=$occurredAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'client_event_id'] = this.clientEventId;
    if (this.domain != null) {
      json[r'domain'] = this.domain;
    } else {
      json[r'domain'] = null;
    }
    if (this.driftMinutes != null) {
      json[r'drift_minutes'] = this.driftMinutes;
    } else {
      json[r'drift_minutes'] = null;
    }
    json[r'event_type'] = this.eventType;
    if (this.occurredAt != null) {
      json[r'occurred_at'] = this.occurredAt!.toUtc().toIso8601String();
    } else {
      json[r'occurred_at'] = null;
    }
    return json;
  }

  /// Returns a new [DriftEventRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DriftEventRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DriftEventRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DriftEventRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DriftEventRequest(
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        domain: mapValueOfType<String>(json, r'domain'),
        driftMinutes: mapValueOfType<double>(json, r'drift_minutes'),
        eventType: mapValueOfType<String>(json, r'event_type')!,
        occurredAt: mapDateTime(json, r'occurred_at', r''),
      );
    }
    return null;
  }

  static List<DriftEventRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DriftEventRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DriftEventRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DriftEventRequest> mapFromJson(dynamic json) {
    final map = <String, DriftEventRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DriftEventRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DriftEventRequest-objects as value to a dart map
  static Map<String, List<DriftEventRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DriftEventRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DriftEventRequest.listFromJson(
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
    'event_type',
  };
}
