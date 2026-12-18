//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrayerBatchResponse {
  /// Returns a new [PrayerBatchResponse] instance.
  PrayerBatchResponse({
    required this.duplicateCount,
    required this.failedCount,
    required this.persistedCount,
    this.results = const [],
  });

  /// Entries that replayed an existing `client_event_id`.
  ///
  /// Minimum value: 0
  int duplicateCount;

  /// Entries rejected by validation.
  ///
  /// Minimum value: 0
  int failedCount;

  /// Entries that inserted a new row or updated one.
  ///
  /// Minimum value: 0
  int persistedCount;

  /// Per-entry results in request order.
  List<PrayerBatchItemDto> results;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrayerBatchResponse &&
          other.duplicateCount == duplicateCount &&
          other.failedCount == failedCount &&
          other.persistedCount == persistedCount &&
          _deepEquality.equals(other.results, results);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (duplicateCount.hashCode) +
      (failedCount.hashCode) +
      (persistedCount.hashCode) +
      (results.hashCode);

  @override
  String toString() =>
      'PrayerBatchResponse[duplicateCount=$duplicateCount, failedCount=$failedCount, persistedCount=$persistedCount, results=$results]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'duplicate_count'] = this.duplicateCount;
    json[r'failed_count'] = this.failedCount;
    json[r'persisted_count'] = this.persistedCount;
    json[r'results'] = this.results;
    return json;
  }

  /// Returns a new [PrayerBatchResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrayerBatchResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrayerBatchResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrayerBatchResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrayerBatchResponse(
        duplicateCount: mapValueOfType<int>(json, r'duplicate_count')!,
        failedCount: mapValueOfType<int>(json, r'failed_count')!,
        persistedCount: mapValueOfType<int>(json, r'persisted_count')!,
        results: PrayerBatchItemDto.listFromJson(json[r'results']),
      );
    }
    return null;
  }

  static List<PrayerBatchResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrayerBatchResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrayerBatchResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrayerBatchResponse> mapFromJson(dynamic json) {
    final map = <String, PrayerBatchResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrayerBatchResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrayerBatchResponse-objects as value to a dart map
  static Map<String, List<PrayerBatchResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrayerBatchResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrayerBatchResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'duplicate_count',
    'failed_count',
    'persisted_count',
    'results',
  };
}
