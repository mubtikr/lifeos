//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UnlockCriteriaDto {
  /// Returns a new [UnlockCriteriaDto] instance.
  UnlockCriteriaDto({
    required this.activeBuilding,
    this.blocking = const [],
    required this.code,
    required this.continuousTargetDays,
    required this.criteria,
    required this.stabilityThresholdPct,
  });

  /// Active building habits occupying the Capacity Cap.
  ///
  /// Minimum value: 0
  int activeBuilding;

  /// Structured blocking conditions (localized client-side).
  List<UnlockBlockerDto> blocking;

  /// Stable machine code (`incubator_capacity_cap`).
  String code;

  /// Continuous target-volume days accumulated by the waiting habit.
  ///
  /// Minimum value: 0
  int continuousTargetDays;

  /// Human-readable unlocking explanation.
  String criteria;

  /// Automaticity threshold (%) the criteria refer to.
  ///
  /// Minimum value: 0
  int stabilityThresholdPct;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnlockCriteriaDto &&
          other.activeBuilding == activeBuilding &&
          _deepEquality.equals(other.blocking, blocking) &&
          other.code == code &&
          other.continuousTargetDays == continuousTargetDays &&
          other.criteria == criteria &&
          other.stabilityThresholdPct == stabilityThresholdPct;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (activeBuilding.hashCode) +
      (blocking.hashCode) +
      (code.hashCode) +
      (continuousTargetDays.hashCode) +
      (criteria.hashCode) +
      (stabilityThresholdPct.hashCode);

  @override
  String toString() =>
      'UnlockCriteriaDto[activeBuilding=$activeBuilding, blocking=$blocking, code=$code, continuousTargetDays=$continuousTargetDays, criteria=$criteria, stabilityThresholdPct=$stabilityThresholdPct]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active_building'] = this.activeBuilding;
    json[r'blocking'] = this.blocking;
    json[r'code'] = this.code;
    json[r'continuous_target_days'] = this.continuousTargetDays;
    json[r'criteria'] = this.criteria;
    json[r'stability_threshold_pct'] = this.stabilityThresholdPct;
    return json;
  }

  /// Returns a new [UnlockCriteriaDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UnlockCriteriaDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UnlockCriteriaDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UnlockCriteriaDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UnlockCriteriaDto(
        activeBuilding: mapValueOfType<int>(json, r'active_building')!,
        blocking: UnlockBlockerDto.listFromJson(json[r'blocking']),
        code: mapValueOfType<String>(json, r'code')!,
        continuousTargetDays:
            mapValueOfType<int>(json, r'continuous_target_days')!,
        criteria: mapValueOfType<String>(json, r'criteria')!,
        stabilityThresholdPct:
            mapValueOfType<int>(json, r'stability_threshold_pct')!,
      );
    }
    return null;
  }

  static List<UnlockCriteriaDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UnlockCriteriaDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UnlockCriteriaDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UnlockCriteriaDto> mapFromJson(dynamic json) {
    final map = <String, UnlockCriteriaDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UnlockCriteriaDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UnlockCriteriaDto-objects as value to a dart map
  static Map<String, List<UnlockCriteriaDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UnlockCriteriaDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UnlockCriteriaDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'active_building',
    'blocking',
    'code',
    'continuous_target_days',
    'criteria',
    'stability_threshold_pct',
  };
}
