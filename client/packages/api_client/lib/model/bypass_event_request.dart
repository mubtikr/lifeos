//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BypassEventRequest {
  /// Returns a new [BypassEventRequest] instance.
  BypassEventRequest({
    required this.channel,
    required this.clientEventId,
    this.domain,
    this.emergencyReason,
    this.occurredAt,
    this.statement,
  });

  /// Bypass channel (`notification`, `banner`, `lock_screen`, ...).
  String channel;

  /// Producer-generated dedup key (unique per user).
  String clientEventId;

  /// Sanitized destination domain.
  String? domain;

  /// Emergency reason, when the override was used.
  String? emergencyReason;

  /// When the bypass happened (RFC 3339); defaults to now.
  DateTime? occurredAt;

  /// Short user statement.
  String? statement;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BypassEventRequest &&
          other.channel == channel &&
          other.clientEventId == clientEventId &&
          other.domain == domain &&
          other.emergencyReason == emergencyReason &&
          other.occurredAt == occurredAt &&
          other.statement == statement;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (channel.hashCode) +
      (clientEventId.hashCode) +
      (domain == null ? 0 : domain!.hashCode) +
      (emergencyReason == null ? 0 : emergencyReason!.hashCode) +
      (occurredAt == null ? 0 : occurredAt!.hashCode) +
      (statement == null ? 0 : statement!.hashCode);

  @override
  String toString() =>
      'BypassEventRequest[channel=$channel, clientEventId=$clientEventId, domain=$domain, emergencyReason=$emergencyReason, occurredAt=$occurredAt, statement=$statement]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'channel'] = this.channel;
    json[r'client_event_id'] = this.clientEventId;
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
    if (this.occurredAt != null) {
      json[r'occurred_at'] = this.occurredAt!.toUtc().toIso8601String();
    } else {
      json[r'occurred_at'] = null;
    }
    if (this.statement != null) {
      json[r'statement'] = this.statement;
    } else {
      json[r'statement'] = null;
    }
    return json;
  }

  /// Returns a new [BypassEventRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BypassEventRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BypassEventRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BypassEventRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BypassEventRequest(
        channel: mapValueOfType<String>(json, r'channel')!,
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        domain: mapValueOfType<String>(json, r'domain'),
        emergencyReason: mapValueOfType<String>(json, r'emergency_reason'),
        occurredAt: mapDateTime(json, r'occurred_at', r''),
        statement: mapValueOfType<String>(json, r'statement'),
      );
    }
    return null;
  }

  static List<BypassEventRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BypassEventRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BypassEventRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BypassEventRequest> mapFromJson(dynamic json) {
    final map = <String, BypassEventRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BypassEventRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BypassEventRequest-objects as value to a dart map
  static Map<String, List<BypassEventRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BypassEventRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BypassEventRequest.listFromJson(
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
  };
}
