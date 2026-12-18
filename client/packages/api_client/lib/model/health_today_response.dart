//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HealthTodayResponse {
  /// Returns a new [HealthTodayResponse] instance.
  HealthTodayResponse({
    this.actions = const [],
    this.alerts = const [],
    required this.date,
    this.habits = const [],
    this.labs = const [],
    this.readiness,
    required this.stockDueCount,
  });

  /// Today's actionable plan items.
  List<TodayActionDto> actions;

  /// Alerts (conflicts, refills, anomalies).
  List<HealthAlertDto> alerts;

  /// Local calendar day.
  DateTime date;

  /// Active habits with today's check-in state.
  List<HabitDto> habits;

  /// Lab results available to the Today cards.
  List<LabResultDto> labs;

  /// Persisted readiness, when available.
  ReadinessResponse? readiness;

  /// Active regimens at or below their refill threshold.
  ///
  /// Minimum value: 0
  int stockDueCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthTodayResponse &&
          _deepEquality.equals(other.actions, actions) &&
          _deepEquality.equals(other.alerts, alerts) &&
          other.date == date &&
          _deepEquality.equals(other.habits, habits) &&
          _deepEquality.equals(other.labs, labs) &&
          other.readiness == readiness &&
          other.stockDueCount == stockDueCount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (actions.hashCode) +
      (alerts.hashCode) +
      (date.hashCode) +
      (habits.hashCode) +
      (labs.hashCode) +
      (readiness == null ? 0 : readiness!.hashCode) +
      (stockDueCount.hashCode);

  @override
  String toString() =>
      'HealthTodayResponse[actions=$actions, alerts=$alerts, date=$date, habits=$habits, labs=$labs, readiness=$readiness, stockDueCount=$stockDueCount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'actions'] = this.actions;
    json[r'alerts'] = this.alerts;
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    json[r'habits'] = this.habits;
    json[r'labs'] = this.labs;
    if (this.readiness != null) {
      json[r'readiness'] = this.readiness;
    } else {
      json[r'readiness'] = null;
    }
    json[r'stock_due_count'] = this.stockDueCount;
    return json;
  }

  /// Returns a new [HealthTodayResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HealthTodayResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HealthTodayResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HealthTodayResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HealthTodayResponse(
        actions: TodayActionDto.listFromJson(json[r'actions']),
        alerts: HealthAlertDto.listFromJson(json[r'alerts']),
        date: mapDateTime(json, r'date', r'')!,
        habits: HabitDto.listFromJson(json[r'habits']),
        labs: LabResultDto.listFromJson(json[r'labs']),
        readiness: ReadinessResponse.fromJson(json[r'readiness']),
        stockDueCount: mapValueOfType<int>(json, r'stock_due_count')!,
      );
    }
    return null;
  }

  static List<HealthTodayResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HealthTodayResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HealthTodayResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HealthTodayResponse> mapFromJson(dynamic json) {
    final map = <String, HealthTodayResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HealthTodayResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HealthTodayResponse-objects as value to a dart map
  static Map<String, List<HealthTodayResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HealthTodayResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HealthTodayResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'actions',
    'alerts',
    'date',
    'habits',
    'labs',
    'stock_due_count',
  };
}
