//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ShortcutEventDto {
  /// Returns a new [ShortcutEventDto] instance.
  ShortcutEventDto({
    required this.action,
    this.clientEventId,
    this.id,
    required this.occurredAtIso,
    required this.transactionId,
    required this.type,
  });

  /// Action (`confirm` or `edit`).
  String action;

  /// Alternate event id.
  String? clientEventId;

  /// Event id (primary idempotency key).
  String? id;

  /// RFC 3339 event timestamp.
  String occurredAtIso;

  /// Target transaction.
  String transactionId;

  /// Event type (`review_action`).
  String type;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShortcutEventDto &&
          other.action == action &&
          other.clientEventId == clientEventId &&
          other.id == id &&
          other.occurredAtIso == occurredAtIso &&
          other.transactionId == transactionId &&
          other.type == type;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (action.hashCode) +
      (clientEventId == null ? 0 : clientEventId!.hashCode) +
      (id == null ? 0 : id!.hashCode) +
      (occurredAtIso.hashCode) +
      (transactionId.hashCode) +
      (type.hashCode);

  @override
  String toString() =>
      'ShortcutEventDto[action=$action, clientEventId=$clientEventId, id=$id, occurredAtIso=$occurredAtIso, transactionId=$transactionId, type=$type]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'action'] = this.action;
    if (this.clientEventId != null) {
      json[r'client_event_id'] = this.clientEventId;
    } else {
      json[r'client_event_id'] = null;
    }
    if (this.id != null) {
      json[r'id'] = this.id;
    } else {
      json[r'id'] = null;
    }
    json[r'occurred_at_iso'] = this.occurredAtIso;
    json[r'transaction_id'] = this.transactionId;
    json[r'type'] = this.type;
    return json;
  }

  /// Returns a new [ShortcutEventDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ShortcutEventDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ShortcutEventDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ShortcutEventDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ShortcutEventDto(
        action: mapValueOfType<String>(json, r'action')!,
        clientEventId: mapValueOfType<String>(json, r'client_event_id'),
        id: mapValueOfType<String>(json, r'id'),
        occurredAtIso: mapValueOfType<String>(json, r'occurred_at_iso')!,
        transactionId: mapValueOfType<String>(json, r'transaction_id')!,
        type: mapValueOfType<String>(json, r'type')!,
      );
    }
    return null;
  }

  static List<ShortcutEventDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ShortcutEventDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ShortcutEventDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ShortcutEventDto> mapFromJson(dynamic json) {
    final map = <String, ShortcutEventDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ShortcutEventDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ShortcutEventDto-objects as value to a dart map
  static Map<String, List<ShortcutEventDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ShortcutEventDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ShortcutEventDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'action',
    'occurred_at_iso',
    'transaction_id',
    'type',
  };
}
