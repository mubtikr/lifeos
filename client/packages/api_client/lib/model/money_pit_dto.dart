//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MoneyPitDto {
  /// Returns a new [MoneyPitDto] instance.
  MoneyPitDto({
    required this.flagged,
    required this.liveMarketValue,
    required this.repairRatioPct,
    required this.thresholdPct,
    required this.trailing12mRepairs,
  });

  /// True when repairs exceed the threshold.
  bool flagged;

  /// Current live market value.
  String liveMarketValue;

  /// Repair ratio percentage of live value.
  String repairRatioPct;

  /// Configured threshold percentage.
  String thresholdPct;

  /// Trailing 12-month repair total.
  String trailing12mRepairs;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MoneyPitDto &&
          other.flagged == flagged &&
          other.liveMarketValue == liveMarketValue &&
          other.repairRatioPct == repairRatioPct &&
          other.thresholdPct == thresholdPct &&
          other.trailing12mRepairs == trailing12mRepairs;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (flagged.hashCode) +
      (liveMarketValue.hashCode) +
      (repairRatioPct.hashCode) +
      (thresholdPct.hashCode) +
      (trailing12mRepairs.hashCode);

  @override
  String toString() =>
      'MoneyPitDto[flagged=$flagged, liveMarketValue=$liveMarketValue, repairRatioPct=$repairRatioPct, thresholdPct=$thresholdPct, trailing12mRepairs=$trailing12mRepairs]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'flagged'] = this.flagged;
    json[r'live_market_value'] = this.liveMarketValue;
    json[r'repair_ratio_pct'] = this.repairRatioPct;
    json[r'threshold_pct'] = this.thresholdPct;
    json[r'trailing_12m_repairs'] = this.trailing12mRepairs;
    return json;
  }

  /// Returns a new [MoneyPitDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MoneyPitDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MoneyPitDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MoneyPitDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MoneyPitDto(
        flagged: mapValueOfType<bool>(json, r'flagged')!,
        liveMarketValue: mapValueOfType<String>(json, r'live_market_value')!,
        repairRatioPct: mapValueOfType<String>(json, r'repair_ratio_pct')!,
        thresholdPct: mapValueOfType<String>(json, r'threshold_pct')!,
        trailing12mRepairs:
            mapValueOfType<String>(json, r'trailing_12m_repairs')!,
      );
    }
    return null;
  }

  static List<MoneyPitDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MoneyPitDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MoneyPitDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MoneyPitDto> mapFromJson(dynamic json) {
    final map = <String, MoneyPitDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MoneyPitDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MoneyPitDto-objects as value to a dart map
  static Map<String, List<MoneyPitDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MoneyPitDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MoneyPitDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'flagged',
    'live_market_value',
    'repair_ratio_pct',
    'threshold_pct',
    'trailing_12m_repairs',
  };
}
