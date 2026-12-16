//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SyncResponse {
  /// Returns a new [SyncResponse] instance.
  SyncResponse({
    required this.created,
    required this.detected,
  });

  /// Newly created subscription rows.
  ///
  /// Minimum value: 0
  int created;

  /// Recurring merchant groups detected.
  ///
  /// Minimum value: 0
  int detected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncResponse &&
          other.created == created &&
          other.detected == detected;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (created.hashCode) + (detected.hashCode);

  @override
  String toString() => 'SyncResponse[created=$created, detected=$detected]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created'] = this.created;
    json[r'detected'] = this.detected;
    return json;
  }

  /// Returns a new [SyncResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SyncResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SyncResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SyncResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SyncResponse(
        created: mapValueOfType<int>(json, r'created')!,
        detected: mapValueOfType<int>(json, r'detected')!,
      );
    }
    return null;
  }

  static List<SyncResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SyncResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SyncResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SyncResponse> mapFromJson(dynamic json) {
    final map = <String, SyncResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SyncResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SyncResponse-objects as value to a dart map
  static Map<String, List<SyncResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SyncResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SyncResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'created',
    'detected',
  };
}
