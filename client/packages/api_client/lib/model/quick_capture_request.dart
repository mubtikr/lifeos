//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuickCaptureRequest {
  /// Returns a new [QuickCaptureRequest] instance.
  QuickCaptureRequest({
    required this.capturedAt,
    required this.clientEventId,
    required this.kind,
    required this.payload,
    this.source_,
  });

  /// RFC 3339 capture timestamp from the client.
  String capturedAt;

  /// Client-generated event id (1..=128 chars); fallback dedupe key.
  String clientEventId;

  /// `expense`, `task`, `idea` or `book_quote`.
  String kind;

  /// Module-specific payload object: expense `{amount: \"12.50\", currency?: \"EGP\"}`; task `{title}`; idea `{text|title}`; book_quote `{quote|text, book_title?}`.
  Object payload;

  /// Optional source surface (`today`, `widget`, ...).
  String? source_;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuickCaptureRequest &&
          other.capturedAt == capturedAt &&
          other.clientEventId == clientEventId &&
          other.kind == kind &&
          other.payload == payload &&
          other.source_ == source_;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (capturedAt.hashCode) +
      (clientEventId.hashCode) +
      (kind.hashCode) +
      (payload.hashCode) +
      (source_ == null ? 0 : source_!.hashCode);

  @override
  String toString() =>
      'QuickCaptureRequest[capturedAt=$capturedAt, clientEventId=$clientEventId, kind=$kind, payload=$payload, source_=$source_]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'captured_at'] = this.capturedAt;
    json[r'client_event_id'] = this.clientEventId;
    json[r'kind'] = this.kind;
    json[r'payload'] = this.payload;
    if (this.source_ != null) {
      json[r'source'] = this.source_;
    } else {
      json[r'source'] = null;
    }
    return json;
  }

  /// Returns a new [QuickCaptureRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuickCaptureRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "QuickCaptureRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "QuickCaptureRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return QuickCaptureRequest(
        capturedAt: mapValueOfType<String>(json, r'captured_at')!,
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        payload: mapValueOfType<Object>(json, r'payload')!,
        source_: mapValueOfType<String>(json, r'source'),
      );
    }
    return null;
  }

  static List<QuickCaptureRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <QuickCaptureRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuickCaptureRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuickCaptureRequest> mapFromJson(dynamic json) {
    final map = <String, QuickCaptureRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuickCaptureRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuickCaptureRequest-objects as value to a dart map
  static Map<String, List<QuickCaptureRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<QuickCaptureRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuickCaptureRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'captured_at',
    'client_event_id',
    'kind',
    'payload',
  };
}
