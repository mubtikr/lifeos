//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TelemetryBatchResponse {
  /// Returns a new [TelemetryBatchResponse] instance.
  TelemetryBatchResponse({
    required this.duplicates,
    required this.persisted,
  });

  /// Blocks already stored (same `client_event_id` + `started_at`).
  ///
  /// Minimum value: 0
  int duplicates;

  /// Blocks newly persisted.
  ///
  /// Minimum value: 0
  int persisted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TelemetryBatchResponse &&
          other.duplicates == duplicates &&
          other.persisted == persisted;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (duplicates.hashCode) + (persisted.hashCode);

  @override
  String toString() =>
      'TelemetryBatchResponse[duplicates=$duplicates, persisted=$persisted]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'duplicates'] = this.duplicates;
    json[r'persisted'] = this.persisted;
    return json;
  }

  /// Returns a new [TelemetryBatchResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TelemetryBatchResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TelemetryBatchResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TelemetryBatchResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TelemetryBatchResponse(
        duplicates: mapValueOfType<int>(json, r'duplicates')!,
        persisted: mapValueOfType<int>(json, r'persisted')!,
      );
    }
    return null;
  }

  static List<TelemetryBatchResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TelemetryBatchResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TelemetryBatchResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TelemetryBatchResponse> mapFromJson(dynamic json) {
    final map = <String, TelemetryBatchResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TelemetryBatchResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TelemetryBatchResponse-objects as value to a dart map
  static Map<String, List<TelemetryBatchResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TelemetryBatchResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TelemetryBatchResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'duplicates',
    'persisted',
  };
}
