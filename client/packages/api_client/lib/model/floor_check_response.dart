//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FloorCheckResponse {
  /// Returns a new [FloorCheckResponse] instance.
  FloorCheckResponse({
    this.breached = const [],
    this.dipped = const [],
    required this.guardedChecked,
  });

  /// Ties currently breached.
  List<FloorBreachDto> breached;

  /// Ties that newly crossed into breached (each emitted `relationship.floor_dipped`).
  List<FloorBreachDto> dipped;

  /// Guarded relationships evaluated.
  ///
  /// Minimum value: 0
  int guardedChecked;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FloorCheckResponse &&
          _deepEquality.equals(other.breached, breached) &&
          _deepEquality.equals(other.dipped, dipped) &&
          other.guardedChecked == guardedChecked;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (breached.hashCode) + (dipped.hashCode) + (guardedChecked.hashCode);

  @override
  String toString() =>
      'FloorCheckResponse[breached=$breached, dipped=$dipped, guardedChecked=$guardedChecked]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'breached'] = this.breached;
    json[r'dipped'] = this.dipped;
    json[r'guarded_checked'] = this.guardedChecked;
    return json;
  }

  /// Returns a new [FloorCheckResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FloorCheckResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FloorCheckResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FloorCheckResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FloorCheckResponse(
        breached: FloorBreachDto.listFromJson(json[r'breached']),
        dipped: FloorBreachDto.listFromJson(json[r'dipped']),
        guardedChecked: mapValueOfType<int>(json, r'guarded_checked')!,
      );
    }
    return null;
  }

  static List<FloorCheckResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FloorCheckResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FloorCheckResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FloorCheckResponse> mapFromJson(dynamic json) {
    final map = <String, FloorCheckResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FloorCheckResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FloorCheckResponse-objects as value to a dart map
  static Map<String, List<FloorCheckResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FloorCheckResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FloorCheckResponse.listFromJson(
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
    'dipped',
    'guarded_checked',
  };
}
