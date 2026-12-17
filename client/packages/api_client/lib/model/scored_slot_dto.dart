//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ScoredSlotDto {
  /// Returns a new [ScoredSlotDto] instance.
  ScoredSlotDto({
    required this.compatibility,
    required this.curveFit,
    required this.end,
    required this.readinessFit,
    required this.start,
    required this.total,
  });

  /// Combined compatibility after clustering/context adjustments (0–100).
  ///
  /// Minimum value: 0
  int compatibility;

  /// Curve compatibility for the profile (0–100).
  ///
  /// Minimum value: 0
  int curveFit;

  /// Slot end instant (UTC).
  DateTime end;

  /// Readiness compatibility for the profile (0–100).
  ///
  /// Minimum value: 0
  int readinessFit;

  /// Slot start instant (UTC), aligned to the 15-minute grid.
  DateTime start;

  /// PriorityScore-weighted ranking total (exact decimal string).
  String total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScoredSlotDto &&
          other.compatibility == compatibility &&
          other.curveFit == curveFit &&
          other.end == end &&
          other.readinessFit == readinessFit &&
          other.start == start &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (compatibility.hashCode) +
      (curveFit.hashCode) +
      (end.hashCode) +
      (readinessFit.hashCode) +
      (start.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'ScoredSlotDto[compatibility=$compatibility, curveFit=$curveFit, end=$end, readinessFit=$readinessFit, start=$start, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'compatibility'] = this.compatibility;
    json[r'curve_fit'] = this.curveFit;
    json[r'end'] = this.end.toUtc().toIso8601String();
    json[r'readiness_fit'] = this.readinessFit;
    json[r'start'] = this.start.toUtc().toIso8601String();
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [ScoredSlotDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ScoredSlotDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ScoredSlotDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ScoredSlotDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ScoredSlotDto(
        compatibility: mapValueOfType<int>(json, r'compatibility')!,
        curveFit: mapValueOfType<int>(json, r'curve_fit')!,
        end: mapDateTime(json, r'end', r'')!,
        readinessFit: mapValueOfType<int>(json, r'readiness_fit')!,
        start: mapDateTime(json, r'start', r'')!,
        total: mapValueOfType<String>(json, r'total')!,
      );
    }
    return null;
  }

  static List<ScoredSlotDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ScoredSlotDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ScoredSlotDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ScoredSlotDto> mapFromJson(dynamic json) {
    final map = <String, ScoredSlotDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ScoredSlotDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ScoredSlotDto-objects as value to a dart map
  static Map<String, List<ScoredSlotDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ScoredSlotDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ScoredSlotDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'compatibility',
    'curve_fit',
    'end',
    'readiness_fit',
    'start',
    'total',
  };
}
