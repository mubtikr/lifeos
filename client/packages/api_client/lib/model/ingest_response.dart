//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IngestResponse {
  /// Returns a new [IngestResponse] instance.
  IngestResponse({
    required this.duplicates,
    required this.persisted,
  });

  /// Samples suppressed by the idempotency constraint.
  ///
  /// Minimum value: 0
  int duplicates;

  /// Samples inserted by this call.
  ///
  /// Minimum value: 0
  int persisted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IngestResponse &&
          other.duplicates == duplicates &&
          other.persisted == persisted;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (duplicates.hashCode) + (persisted.hashCode);

  @override
  String toString() =>
      'IngestResponse[duplicates=$duplicates, persisted=$persisted]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'duplicates'] = this.duplicates;
    json[r'persisted'] = this.persisted;
    return json;
  }

  /// Returns a new [IngestResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IngestResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "IngestResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "IngestResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return IngestResponse(
        duplicates: mapValueOfType<int>(json, r'duplicates')!,
        persisted: mapValueOfType<int>(json, r'persisted')!,
      );
    }
    return null;
  }

  static List<IngestResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IngestResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IngestResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IngestResponse> mapFromJson(dynamic json) {
    final map = <String, IngestResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IngestResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IngestResponse-objects as value to a dart map
  static Map<String, List<IngestResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IngestResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IngestResponse.listFromJson(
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
