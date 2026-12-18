//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FloorStatusResponse {
  /// Returns a new [FloorStatusResponse] instance.
  FloorStatusResponse({
    this.breached = const [],
    required this.breachedCount,
    this.dueSoon = const [],
    required this.dueSoonCount,
    required this.generatedAt,
    required this.guardedCount,
    required this.okCount,
  });

  /// Breached ties, most overdue first.
  List<FloorBreachDto> breached;

  /// Guarded ties currently breached.
  ///
  /// Minimum value: 0
  int breachedCount;

  /// Ties due soon.
  List<FloorBreachDto> dueSoon;

  /// Guarded ties approaching cadence.
  ///
  /// Minimum value: 0
  int dueSoonCount;

  /// Evaluation instant (RFC 3339).
  String generatedAt;

  /// Floor-guarded ties evaluated.
  ///
  /// Minimum value: 0
  int guardedCount;

  /// Guarded ties on ok cadence.
  ///
  /// Minimum value: 0
  int okCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FloorStatusResponse &&
          _deepEquality.equals(other.breached, breached) &&
          other.breachedCount == breachedCount &&
          _deepEquality.equals(other.dueSoon, dueSoon) &&
          other.dueSoonCount == dueSoonCount &&
          other.generatedAt == generatedAt &&
          other.guardedCount == guardedCount &&
          other.okCount == okCount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (breached.hashCode) +
      (breachedCount.hashCode) +
      (dueSoon.hashCode) +
      (dueSoonCount.hashCode) +
      (generatedAt.hashCode) +
      (guardedCount.hashCode) +
      (okCount.hashCode);

  @override
  String toString() =>
      'FloorStatusResponse[breached=$breached, breachedCount=$breachedCount, dueSoon=$dueSoon, dueSoonCount=$dueSoonCount, generatedAt=$generatedAt, guardedCount=$guardedCount, okCount=$okCount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'breached'] = this.breached;
    json[r'breached_count'] = this.breachedCount;
    json[r'due_soon'] = this.dueSoon;
    json[r'due_soon_count'] = this.dueSoonCount;
    json[r'generated_at'] = this.generatedAt;
    json[r'guarded_count'] = this.guardedCount;
    json[r'ok_count'] = this.okCount;
    return json;
  }

  /// Returns a new [FloorStatusResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FloorStatusResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FloorStatusResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FloorStatusResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FloorStatusResponse(
        breached: FloorBreachDto.listFromJson(json[r'breached']),
        breachedCount: mapValueOfType<int>(json, r'breached_count')!,
        dueSoon: FloorBreachDto.listFromJson(json[r'due_soon']),
        dueSoonCount: mapValueOfType<int>(json, r'due_soon_count')!,
        generatedAt: mapValueOfType<String>(json, r'generated_at')!,
        guardedCount: mapValueOfType<int>(json, r'guarded_count')!,
        okCount: mapValueOfType<int>(json, r'ok_count')!,
      );
    }
    return null;
  }

  static List<FloorStatusResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FloorStatusResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FloorStatusResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FloorStatusResponse> mapFromJson(dynamic json) {
    final map = <String, FloorStatusResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FloorStatusResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FloorStatusResponse-objects as value to a dart map
  static Map<String, List<FloorStatusResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FloorStatusResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FloorStatusResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'breached',
    'breached_count',
    'due_soon',
    'due_soon_count',
    'generated_at',
    'guarded_count',
    'ok_count',
  };
}
