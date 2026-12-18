//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuickCaptureResponse {
  /// Returns a new [QuickCaptureResponse] instance.
  QuickCaptureResponse({
    required this.capturedAt,
    required this.clientEventId,
    required this.id,
    required this.kind,
    required this.replayed,
    required this.status,
    this.targetId,
    this.targetType,
  });

  /// ISO-8601 capture timestamp.
  String capturedAt;

  /// Echoed client event id.
  String clientEventId;

  /// Capture id.
  String id;

  /// Capture kind.
  String kind;

  /// True when the response is an idempotent replay of an existing row.
  bool replayed;

  /// `queued` until a module worker promotes it.
  String status;

  /// Optional promoted target id.
  String? targetId;

  /// Optional promoted target type.
  String? targetType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuickCaptureResponse &&
          other.capturedAt == capturedAt &&
          other.clientEventId == clientEventId &&
          other.id == id &&
          other.kind == kind &&
          other.replayed == replayed &&
          other.status == status &&
          other.targetId == targetId &&
          other.targetType == targetType;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (capturedAt.hashCode) +
      (clientEventId.hashCode) +
      (id.hashCode) +
      (kind.hashCode) +
      (replayed.hashCode) +
      (status.hashCode) +
      (targetId == null ? 0 : targetId!.hashCode) +
      (targetType == null ? 0 : targetType!.hashCode);

  @override
  String toString() =>
      'QuickCaptureResponse[capturedAt=$capturedAt, clientEventId=$clientEventId, id=$id, kind=$kind, replayed=$replayed, status=$status, targetId=$targetId, targetType=$targetType]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'captured_at'] = this.capturedAt;
    json[r'client_event_id'] = this.clientEventId;
    json[r'id'] = this.id;
    json[r'kind'] = this.kind;
    json[r'replayed'] = this.replayed;
    json[r'status'] = this.status;
    if (this.targetId != null) {
      json[r'target_id'] = this.targetId;
    } else {
      json[r'target_id'] = null;
    }
    if (this.targetType != null) {
      json[r'target_type'] = this.targetType;
    } else {
      json[r'target_type'] = null;
    }
    return json;
  }

  /// Returns a new [QuickCaptureResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuickCaptureResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "QuickCaptureResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "QuickCaptureResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return QuickCaptureResponse(
        capturedAt: mapValueOfType<String>(json, r'captured_at')!,
        clientEventId: mapValueOfType<String>(json, r'client_event_id')!,
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        replayed: mapValueOfType<bool>(json, r'replayed')!,
        status: mapValueOfType<String>(json, r'status')!,
        targetId: mapValueOfType<String>(json, r'target_id'),
        targetType: mapValueOfType<String>(json, r'target_type'),
      );
    }
    return null;
  }

  static List<QuickCaptureResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <QuickCaptureResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuickCaptureResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuickCaptureResponse> mapFromJson(dynamic json) {
    final map = <String, QuickCaptureResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuickCaptureResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuickCaptureResponse-objects as value to a dart map
  static Map<String, List<QuickCaptureResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<QuickCaptureResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuickCaptureResponse.listFromJson(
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
    'id',
    'kind',
    'replayed',
    'status',
  };
}
