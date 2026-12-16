//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ProgressionDto {
  /// Returns a new [ProgressionDto] instance.
  ProgressionDto({
    required this.consecutiveMisses,
    this.consistency14dPct,
    required this.continuousTargetDays,
    this.nextStage,
    this.sproutVolumeIncreaseMaxPct,
    this.sproutVolumeIncreaseMinPct,
  });

  /// Consecutive missed days at the evaluation date.
  ///
  /// Minimum value: 0
  int consecutiveMisses;

  /// Trailing 14-day execution consistency as a decimal string, e.g. `\"85.71\"`.
  String? consistency14dPct;

  /// Continuous target-volume days accumulated in Rooted.
  ///
  /// Minimum value: 0
  int continuousTargetDays;

  /// Next lifecycle stage the ladder can reach.
  String? nextStage;

  /// Advisory sprout volume expansion upper bound (+50%).
  ///
  /// Minimum value: 0
  int? sproutVolumeIncreaseMaxPct;

  /// Advisory sprout volume expansion lower bound (+25%).
  ///
  /// Minimum value: 0
  int? sproutVolumeIncreaseMinPct;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProgressionDto &&
          other.consecutiveMisses == consecutiveMisses &&
          other.consistency14dPct == consistency14dPct &&
          other.continuousTargetDays == continuousTargetDays &&
          other.nextStage == nextStage &&
          other.sproutVolumeIncreaseMaxPct == sproutVolumeIncreaseMaxPct &&
          other.sproutVolumeIncreaseMinPct == sproutVolumeIncreaseMinPct;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (consecutiveMisses.hashCode) +
      (consistency14dPct == null ? 0 : consistency14dPct!.hashCode) +
      (continuousTargetDays.hashCode) +
      (nextStage == null ? 0 : nextStage!.hashCode) +
      (sproutVolumeIncreaseMaxPct == null
          ? 0
          : sproutVolumeIncreaseMaxPct!.hashCode) +
      (sproutVolumeIncreaseMinPct == null
          ? 0
          : sproutVolumeIncreaseMinPct!.hashCode);

  @override
  String toString() =>
      'ProgressionDto[consecutiveMisses=$consecutiveMisses, consistency14dPct=$consistency14dPct, continuousTargetDays=$continuousTargetDays, nextStage=$nextStage, sproutVolumeIncreaseMaxPct=$sproutVolumeIncreaseMaxPct, sproutVolumeIncreaseMinPct=$sproutVolumeIncreaseMinPct]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'consecutive_misses'] = this.consecutiveMisses;
    if (this.consistency14dPct != null) {
      json[r'consistency_14d_pct'] = this.consistency14dPct;
    } else {
      json[r'consistency_14d_pct'] = null;
    }
    json[r'continuous_target_days'] = this.continuousTargetDays;
    if (this.nextStage != null) {
      json[r'next_stage'] = this.nextStage;
    } else {
      json[r'next_stage'] = null;
    }
    if (this.sproutVolumeIncreaseMaxPct != null) {
      json[r'sprout_volume_increase_max_pct'] = this.sproutVolumeIncreaseMaxPct;
    } else {
      json[r'sprout_volume_increase_max_pct'] = null;
    }
    if (this.sproutVolumeIncreaseMinPct != null) {
      json[r'sprout_volume_increase_min_pct'] = this.sproutVolumeIncreaseMinPct;
    } else {
      json[r'sprout_volume_increase_min_pct'] = null;
    }
    return json;
  }

  /// Returns a new [ProgressionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ProgressionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ProgressionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ProgressionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ProgressionDto(
        consecutiveMisses: mapValueOfType<int>(json, r'consecutive_misses')!,
        consistency14dPct: mapValueOfType<String>(json, r'consistency_14d_pct'),
        continuousTargetDays:
            mapValueOfType<int>(json, r'continuous_target_days')!,
        nextStage: mapValueOfType<String>(json, r'next_stage'),
        sproutVolumeIncreaseMaxPct:
            mapValueOfType<int>(json, r'sprout_volume_increase_max_pct'),
        sproutVolumeIncreaseMinPct:
            mapValueOfType<int>(json, r'sprout_volume_increase_min_pct'),
      );
    }
    return null;
  }

  static List<ProgressionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ProgressionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProgressionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ProgressionDto> mapFromJson(dynamic json) {
    final map = <String, ProgressionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ProgressionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ProgressionDto-objects as value to a dart map
  static Map<String, List<ProgressionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ProgressionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ProgressionDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'consecutive_misses',
    'continuous_target_days',
  };
}
