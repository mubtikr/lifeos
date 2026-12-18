//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BulkFactsResponse {
  /// Returns a new [BulkFactsResponse] instance.
  BulkFactsResponse({
    required this.failed,
    this.results = const [],
    required this.succeeded,
  });

  /// Number of failed items.
  int failed;

  /// Per-item results in request order.
  List<BulkFactResultDto> results;

  /// Number of successful items.
  int succeeded;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BulkFactsResponse &&
          other.failed == failed &&
          _deepEquality.equals(other.results, results) &&
          other.succeeded == succeeded;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (failed.hashCode) + (results.hashCode) + (succeeded.hashCode);

  @override
  String toString() =>
      'BulkFactsResponse[failed=$failed, results=$results, succeeded=$succeeded]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'failed'] = this.failed;
    json[r'results'] = this.results;
    json[r'succeeded'] = this.succeeded;
    return json;
  }

  /// Returns a new [BulkFactsResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BulkFactsResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BulkFactsResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BulkFactsResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BulkFactsResponse(
        failed: mapValueOfType<int>(json, r'failed')!,
        results: BulkFactResultDto.listFromJson(json[r'results']),
        succeeded: mapValueOfType<int>(json, r'succeeded')!,
      );
    }
    return null;
  }

  static List<BulkFactsResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BulkFactsResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BulkFactsResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BulkFactsResponse> mapFromJson(dynamic json) {
    final map = <String, BulkFactsResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BulkFactsResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BulkFactsResponse-objects as value to a dart map
  static Map<String, List<BulkFactsResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BulkFactsResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BulkFactsResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'failed',
    'results',
    'succeeded',
  };
}
