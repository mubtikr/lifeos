//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DriftEventDto {
  /// Returns a new [DriftEventDto] instance.
  DriftEventDto({
    required this.clientEventId,
    required this.createdAt,
    this.domain,
    this.driftMinutes,
    required this.eventType,
    required this.id,
    required this.occurredAt,
  });

  /// Producer-generated dedup key.
  String clientEventId;

  /// Persistence instant (RFC 3339).
  String createdAt;

  /// Sanitized destination domain.
  String? domain;

  /// Drift minutes reported with the event.
  double? driftMinutes;

  /// `ack|dismiss|closed_tab|returned`.
  String eventType;

  /// Primary key.
  String id;

  /// When the event happened (RFC 3339).
  String occurredAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DriftEventDto &&
          other.clientEventId == clientEventId &&
          other.createdAt == createdAt &&
          other.domain == domain &&
          other.driftMinutes == driftMinutes &&
          other.eventType == eventType &&
          other.id == id &&
          other.occurredAt == occurredAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clientEventId.hashCode) +
      (createdAt.hashCode) +
      (domain == null ? 0 : domain!.hashCode) +
      (driftMinutes == null ? 0 : driftMinutes!.hashCode) +
      (eventType.hashCode) +
      (id.hashCode) +
      (occurredAt.hashCode);

  @override
  String toString() =>
      'DriftEventDto[clientEventId=$clientEventId, createdAt=$createdAt, domain=$domain, driftMinutes=$driftMinutes, eventType=$eventType, id=$id, occurredAt=$occurredAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'client_event_id'] = this.clientEventId;
    json[r'created_at'] = this.createdAt;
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
    json[r'id'] = this.id;
    json[r'occurred_at'] = this.occurredAt;
    return json;
  }

  /// Returns a new [DriftEventDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DriftEventDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DriftEventDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DriftEventDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DriftEventDto(
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        domain: mapValueOfType<String>(json, r'domain'),
        driftMinutes: mapValueOfType<double>(json, r'drift_minutes'),
        eventType: mapValueOfType<String>(json, r'event_type')!,
        id: mapValueOfType<String>(json, r'id')!,
        occurredAt: mapValueOfType<String>(json, r'occurred_at')!,
      );
    }
    return null;
  }

  static List<DriftEventDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DriftEventDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DriftEventDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DriftEventDto> mapFromJson(dynamic json) {
    final map = <String, DriftEventDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DriftEventDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DriftEventDto-objects as value to a dart map
  static Map<String, List<DriftEventDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DriftEventDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DriftEventDto.listFromJson(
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
    'created_at',
    'event_type',
    'id',
    'occurred_at',
  };
}
