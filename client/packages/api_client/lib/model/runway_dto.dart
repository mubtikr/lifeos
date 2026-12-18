//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RunwayDto {
  /// Returns a new [RunwayDto] instance.
  RunwayDto({
    required this.hasOverhead,
    required this.liquidReserves,
    required this.monthlyOverhead,
    required this.monthsTenths,
    required this.windowMonths,
  });

  /// False when the window has no overhead.
  bool hasOverhead;

  /// Liquid reserves (cash + bank + wallet) in the summary currency.
  String liquidReserves;

  /// Average monthly overhead over the runway window.
  String monthlyOverhead;

  /// Runway in tenths of a month.
  int monthsTenths;

  /// Number of months in the trailing window.
  ///
  /// Minimum value: 0
  int windowMonths;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RunwayDto &&
          other.hasOverhead == hasOverhead &&
          other.liquidReserves == liquidReserves &&
          other.monthlyOverhead == monthlyOverhead &&
          other.monthsTenths == monthsTenths &&
          other.windowMonths == windowMonths;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (hasOverhead.hashCode) +
      (liquidReserves.hashCode) +
      (monthlyOverhead.hashCode) +
      (monthsTenths.hashCode) +
      (windowMonths.hashCode);

  @override
  String toString() =>
      'RunwayDto[hasOverhead=$hasOverhead, liquidReserves=$liquidReserves, monthlyOverhead=$monthlyOverhead, monthsTenths=$monthsTenths, windowMonths=$windowMonths]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'has_overhead'] = this.hasOverhead;
    json[r'liquid_reserves'] = this.liquidReserves;
    json[r'monthly_overhead'] = this.monthlyOverhead;
    json[r'months_tenths'] = this.monthsTenths;
    json[r'window_months'] = this.windowMonths;
    return json;
  }

  /// Returns a new [RunwayDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RunwayDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RunwayDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RunwayDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RunwayDto(
        hasOverhead: mapValueOfType<bool>(json, r'has_overhead')!,
        liquidReserves: mapValueOfType<String>(json, r'liquid_reserves')!,
        monthlyOverhead: mapValueOfType<String>(json, r'monthly_overhead')!,
        monthsTenths: mapValueOfType<int>(json, r'months_tenths')!,
        windowMonths: mapValueOfType<int>(json, r'window_months')!,
      );
    }
    return null;
  }

  static List<RunwayDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RunwayDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RunwayDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RunwayDto> mapFromJson(dynamic json) {
    final map = <String, RunwayDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RunwayDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RunwayDto-objects as value to a dart map
  static Map<String, List<RunwayDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RunwayDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RunwayDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'has_overhead',
    'liquid_reserves',
    'monthly_overhead',
    'months_tenths',
    'window_months',
  };
}
