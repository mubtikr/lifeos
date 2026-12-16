//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LogDoseResponse {
  /// Returns a new [LogDoseResponse] instance.
  LogDoseResponse({
    required this.disclaimer,
    required this.log,
    required this.persisted,
    this.pillsRemaining,
    required this.refillDue,
    required this.refillThresholdDays,
    this.rippleShifts = const [],
    this.safeCoffeeMealAt,
  });

  /// Mandatory disclaimer.
  String disclaimer;

  /// Stored or replayed log row.
  RegimenLogDto log;

  /// False on an idempotent replay.
  bool persisted;

  /// Remaining pills.
  int? pillsRemaining;

  /// True when remaining stock is at or below the threshold.
  bool refillDue;

  /// Effective refill threshold.
  int refillThresholdDays;

  /// Slots shifted by a late fasted dose.
  List<RippleShiftDto> rippleShifts;

  /// Exact minute coffee/meal becomes safe (fasted doses).
  String? safeCoffeeMealAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LogDoseResponse &&
          other.disclaimer == disclaimer &&
          other.log == log &&
          other.persisted == persisted &&
          other.pillsRemaining == pillsRemaining &&
          other.refillDue == refillDue &&
          other.refillThresholdDays == refillThresholdDays &&
          _deepEquality.equals(other.rippleShifts, rippleShifts) &&
          other.safeCoffeeMealAt == safeCoffeeMealAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (disclaimer.hashCode) +
      (log.hashCode) +
      (persisted.hashCode) +
      (pillsRemaining == null ? 0 : pillsRemaining!.hashCode) +
      (refillDue.hashCode) +
      (refillThresholdDays.hashCode) +
      (rippleShifts.hashCode) +
      (safeCoffeeMealAt == null ? 0 : safeCoffeeMealAt!.hashCode);

  @override
  String toString() =>
      'LogDoseResponse[disclaimer=$disclaimer, log=$log, persisted=$persisted, pillsRemaining=$pillsRemaining, refillDue=$refillDue, refillThresholdDays=$refillThresholdDays, rippleShifts=$rippleShifts, safeCoffeeMealAt=$safeCoffeeMealAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'disclaimer'] = this.disclaimer;
    json[r'log'] = this.log;
    json[r'persisted'] = this.persisted;
    if (this.pillsRemaining != null) {
      json[r'pills_remaining'] = this.pillsRemaining;
    } else {
      json[r'pills_remaining'] = null;
    }
    json[r'refill_due'] = this.refillDue;
    json[r'refill_threshold_days'] = this.refillThresholdDays;
    json[r'ripple_shifts'] = this.rippleShifts;
    if (this.safeCoffeeMealAt != null) {
      json[r'safe_coffee_meal_at'] = this.safeCoffeeMealAt;
    } else {
      json[r'safe_coffee_meal_at'] = null;
    }
    return json;
  }

  /// Returns a new [LogDoseResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LogDoseResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LogDoseResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LogDoseResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LogDoseResponse(
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
        log: RegimenLogDto.fromJson(json[r'log'])!,
        persisted: mapValueOfType<bool>(json, r'persisted')!,
        pillsRemaining: mapValueOfType<int>(json, r'pills_remaining'),
        refillDue: mapValueOfType<bool>(json, r'refill_due')!,
        refillThresholdDays:
            mapValueOfType<int>(json, r'refill_threshold_days')!,
        rippleShifts: RippleShiftDto.listFromJson(json[r'ripple_shifts']),
        safeCoffeeMealAt: mapValueOfType<String>(json, r'safe_coffee_meal_at'),
      );
    }
    return null;
  }

  static List<LogDoseResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LogDoseResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LogDoseResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LogDoseResponse> mapFromJson(dynamic json) {
    final map = <String, LogDoseResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LogDoseResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LogDoseResponse-objects as value to a dart map
  static Map<String, List<LogDoseResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LogDoseResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LogDoseResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'disclaimer',
    'log',
    'persisted',
    'refill_due',
    'refill_threshold_days',
    'ripple_shifts',
  };
}
