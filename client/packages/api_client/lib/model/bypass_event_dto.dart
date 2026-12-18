//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BypassEventDto {
  /// Returns a new [BypassEventDto] instance.
  BypassEventDto({
    required this.channel,
    required this.clientEventId,
    required this.createdAt,
    this.domain,
    this.emergencyReason,
    required this.id,
    required this.occurredAt,
    this.sessionId,
    this.statement,
  });

  /// Bypass channel.
  String channel;

  /// Producer-generated dedup key.
  String clientEventId;

  /// Persistence instant (RFC 3339).
  String createdAt;

  /// Sanitized destination domain.
  String? domain;

  /// Emergency reason.
  String? emergencyReason;

  /// Primary key.
  String id;

  /// When the bypass happened (RFC 3339).
  String occurredAt;

  /// Active Laser session at capture time, when one existed.
  String? sessionId;

  /// Short user statement.
  String? statement;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BypassEventDto &&
          other.channel == channel &&
          other.clientEventId == clientEventId &&
          other.createdAt == createdAt &&
          other.domain == domain &&
          other.emergencyReason == emergencyReason &&
          other.id == id &&
          other.occurredAt == occurredAt &&
          other.sessionId == sessionId &&
          other.statement == statement;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (channel.hashCode) +
      (clientEventId.hashCode) +
      (createdAt.hashCode) +
      (domain == null ? 0 : domain!.hashCode) +
      (emergencyReason == null ? 0 : emergencyReason!.hashCode) +
      (id.hashCode) +
      (occurredAt.hashCode) +
      (sessionId == null ? 0 : sessionId!.hashCode) +
      (statement == null ? 0 : statement!.hashCode);

  @override
  String toString() =>
      'BypassEventDto[channel=$channel, clientEventId=$clientEventId, createdAt=$createdAt, domain=$domain, emergencyReason=$emergencyReason, id=$id, occurredAt=$occurredAt, sessionId=$sessionId, statement=$statement]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'channel'] = this.channel;
    json[r'client_event_id'] = this.clientEventId;
    json[r'created_at'] = this.createdAt;
    if (this.domain != null) {
      json[r'domain'] = this.domain;
    } else {
      json[r'domain'] = null;
    }
    if (this.emergencyReason != null) {
      json[r'emergency_reason'] = this.emergencyReason;
    } else {
      json[r'emergency_reason'] = null;
    }
    json[r'id'] = this.id;
    json[r'occurred_at'] = this.occurredAt;
    if (this.sessionId != null) {
      json[r'session_id'] = this.sessionId;
    } else {
      json[r'session_id'] = null;
    }
    if (this.statement != null) {
      json[r'statement'] = this.statement;
    } else {
      json[r'statement'] = null;
    }
    return json;
  }

  /// Returns a new [BypassEventDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BypassEventDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BypassEventDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BypassEventDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BypassEventDto(
        channel: mapValueOfType<String>(json, r'channel')!,
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        domain: mapValueOfType<String>(json, r'domain'),
        emergencyReason: mapValueOfType<String>(json, r'emergency_reason'),
        id: mapValueOfType<String>(json, r'id')!,
        occurredAt: mapValueOfType<String>(json, r'occurred_at')!,
        sessionId: mapValueOfType<String>(json, r'session_id'),
        statement: mapValueOfType<String>(json, r'statement'),
      );
    }
    return null;
  }

  static List<BypassEventDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BypassEventDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BypassEventDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BypassEventDto> mapFromJson(dynamic json) {
    final map = <String, BypassEventDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BypassEventDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BypassEventDto-objects as value to a dart map
  static Map<String, List<BypassEventDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BypassEventDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BypassEventDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'channel',
    'client_event_id',
    'created_at',
    'id',
    'occurred_at',
  };
}
