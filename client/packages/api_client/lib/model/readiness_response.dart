//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReadinessResponse {
  /// Returns a new [ReadinessResponse] instance.
  ReadinessResponse({
    this.anomalies = const [],
    this.calibratingDay,
    this.components = const [],
    required this.computedAt,
    required this.date,
    this.highlightScaleToMinutes,
    required this.isCalibrating,
    required this.mode,
    this.score,
    this.sleepHours,
    this.subjectiveScore,
  });

  /// Structured anomalies.
  List<ReadinessAnomalyDto> anomalies;

  /// Day X of 7 while calibrating.
  ///
  /// Minimum value: 0
  int? calibratingDay;

  /// Component breakdown with weights and contributions.
  List<ReadinessComponentDto> components;

  /// Compute instant.
  DateTime computedAt;

  /// Evaluated day.
  DateTime date;

  /// Morning Highlight downscale recommendation.
  ///
  /// Minimum value: 0
  int? highlightScaleToMinutes;

  /// True while fewer than seven days of history exist.
  bool isCalibrating;

  /// `calibrating` or `full`.
  String mode;

  /// Final score 0–100.
  ///
  /// Minimum value: 0
  int? score;

  /// Manual sleep hours captured with the slider.
  double? sleepHours;

  /// Stored subjective slider 1–5.
  ///
  /// Minimum value: 0
  int? subjectiveScore;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadinessResponse &&
          _deepEquality.equals(other.anomalies, anomalies) &&
          other.calibratingDay == calibratingDay &&
          _deepEquality.equals(other.components, components) &&
          other.computedAt == computedAt &&
          other.date == date &&
          other.highlightScaleToMinutes == highlightScaleToMinutes &&
          other.isCalibrating == isCalibrating &&
          other.mode == mode &&
          other.score == score &&
          other.sleepHours == sleepHours &&
          other.subjectiveScore == subjectiveScore;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (anomalies.hashCode) +
      (calibratingDay == null ? 0 : calibratingDay!.hashCode) +
      (components.hashCode) +
      (computedAt.hashCode) +
      (date.hashCode) +
      (highlightScaleToMinutes == null
          ? 0
          : highlightScaleToMinutes!.hashCode) +
      (isCalibrating.hashCode) +
      (mode.hashCode) +
      (score == null ? 0 : score!.hashCode) +
      (sleepHours == null ? 0 : sleepHours!.hashCode) +
      (subjectiveScore == null ? 0 : subjectiveScore!.hashCode);

  @override
  String toString() =>
      'ReadinessResponse[anomalies=$anomalies, calibratingDay=$calibratingDay, components=$components, computedAt=$computedAt, date=$date, highlightScaleToMinutes=$highlightScaleToMinutes, isCalibrating=$isCalibrating, mode=$mode, score=$score, sleepHours=$sleepHours, subjectiveScore=$subjectiveScore]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'anomalies'] = this.anomalies;
    if (this.calibratingDay != null) {
      json[r'calibrating_day'] = this.calibratingDay;
    } else {
      json[r'calibrating_day'] = null;
    }
    json[r'components'] = this.components;
    json[r'computed_at'] = this.computedAt.toUtc().toIso8601String();
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    if (this.highlightScaleToMinutes != null) {
      json[r'highlight_scale_to_minutes'] = this.highlightScaleToMinutes;
    } else {
      json[r'highlight_scale_to_minutes'] = null;
    }
    json[r'is_calibrating'] = this.isCalibrating;
    json[r'mode'] = this.mode;
    if (this.score != null) {
      json[r'score'] = this.score;
    } else {
      json[r'score'] = null;
    }
    if (this.sleepHours != null) {
      json[r'sleep_hours'] = this.sleepHours;
    } else {
      json[r'sleep_hours'] = null;
    }
    if (this.subjectiveScore != null) {
      json[r'subjective_score'] = this.subjectiveScore;
    } else {
      json[r'subjective_score'] = null;
    }
    return json;
  }

  /// Returns a new [ReadinessResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReadinessResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ReadinessResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ReadinessResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ReadinessResponse(
        anomalies: ReadinessAnomalyDto.listFromJson(json[r'anomalies']),
        calibratingDay: mapValueOfType<int>(json, r'calibrating_day'),
        components: ReadinessComponentDto.listFromJson(json[r'components']),
        computedAt: mapDateTime(json, r'computed_at', r'')!,
        date: mapDateTime(json, r'date', r'')!,
        highlightScaleToMinutes:
            mapValueOfType<int>(json, r'highlight_scale_to_minutes'),
        isCalibrating: mapValueOfType<bool>(json, r'is_calibrating')!,
        mode: mapValueOfType<String>(json, r'mode')!,
        score: mapValueOfType<int>(json, r'score'),
        sleepHours: mapValueOfType<double>(json, r'sleep_hours'),
        subjectiveScore: mapValueOfType<int>(json, r'subjective_score'),
      );
    }
    return null;
  }

  static List<ReadinessResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ReadinessResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReadinessResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReadinessResponse> mapFromJson(dynamic json) {
    final map = <String, ReadinessResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReadinessResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReadinessResponse-objects as value to a dart map
  static Map<String, List<ReadinessResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ReadinessResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReadinessResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'anomalies',
    'components',
    'computed_at',
    'date',
    'is_calibrating',
    'mode',
  };
}
