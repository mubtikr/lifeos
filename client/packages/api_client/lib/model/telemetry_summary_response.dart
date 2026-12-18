//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TelemetrySummaryResponse {
  /// Returns a new [TelemetrySummaryResponse] instance.
  TelemetrySummaryResponse({
    required this.date,
    required this.deepWorkSec,
    required this.driftSec,
    this.focusScore,
    this.highlight,
    this.highlightEndsAt,
    this.highlightPlannedStart,
    this.laser,
    required this.otherSec,
    required this.totalSec,
    required this.workMaintenanceSec,
  });

  /// The resolved calendar day (`YYYY-MM-DD`).
  DateTime date;

  /// Deep Work seconds.
  int deepWorkSec;

  /// Drift seconds.
  int driftSec;

  /// Weighted focus score `0..=100` (Deep Work 100%, Work Maintenance 50%); `null` when nothing was tracked for the day.
  ///
  /// Minimum value: 0
  int? focusScore;

  /// Today's locked Highlight, when one exists (popover status + CTA).
  HighlightDto? highlight;

  /// Planned end of today's Highlight window, when scheduled.
  String? highlightEndsAt;

  /// Planned start of today's Highlight window, when scheduled.
  String? highlightPlannedStart;

  /// The active Laser session, when one exists.
  LaserSessionDto? laser;

  /// Unclassified seconds.
  int otherSec;

  /// Total tracked seconds.
  int totalSec;

  /// Work Maintenance seconds.
  int workMaintenanceSec;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TelemetrySummaryResponse &&
          other.date == date &&
          other.deepWorkSec == deepWorkSec &&
          other.driftSec == driftSec &&
          other.focusScore == focusScore &&
          other.highlight == highlight &&
          other.highlightEndsAt == highlightEndsAt &&
          other.highlightPlannedStart == highlightPlannedStart &&
          other.laser == laser &&
          other.otherSec == otherSec &&
          other.totalSec == totalSec &&
          other.workMaintenanceSec == workMaintenanceSec;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (deepWorkSec.hashCode) +
      (driftSec.hashCode) +
      (focusScore == null ? 0 : focusScore!.hashCode) +
      (highlight == null ? 0 : highlight!.hashCode) +
      (highlightEndsAt == null ? 0 : highlightEndsAt!.hashCode) +
      (highlightPlannedStart == null ? 0 : highlightPlannedStart!.hashCode) +
      (laser == null ? 0 : laser!.hashCode) +
      (otherSec.hashCode) +
      (totalSec.hashCode) +
      (workMaintenanceSec.hashCode);

  @override
  String toString() =>
      'TelemetrySummaryResponse[date=$date, deepWorkSec=$deepWorkSec, driftSec=$driftSec, focusScore=$focusScore, highlight=$highlight, highlightEndsAt=$highlightEndsAt, highlightPlannedStart=$highlightPlannedStart, laser=$laser, otherSec=$otherSec, totalSec=$totalSec, workMaintenanceSec=$workMaintenanceSec]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    json[r'deep_work_sec'] = this.deepWorkSec;
    json[r'drift_sec'] = this.driftSec;
    if (this.focusScore != null) {
      json[r'focus_score'] = this.focusScore;
    } else {
      json[r'focus_score'] = null;
    }
    if (this.highlight != null) {
      json[r'highlight'] = this.highlight;
    } else {
      json[r'highlight'] = null;
    }
    if (this.highlightEndsAt != null) {
      json[r'highlight_ends_at'] = this.highlightEndsAt;
    } else {
      json[r'highlight_ends_at'] = null;
    }
    if (this.highlightPlannedStart != null) {
      json[r'highlight_planned_start'] = this.highlightPlannedStart;
    } else {
      json[r'highlight_planned_start'] = null;
    }
    if (this.laser != null) {
      json[r'laser'] = this.laser;
    } else {
      json[r'laser'] = null;
    }
    json[r'other_sec'] = this.otherSec;
    json[r'total_sec'] = this.totalSec;
    json[r'work_maintenance_sec'] = this.workMaintenanceSec;
    return json;
  }

  /// Returns a new [TelemetrySummaryResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TelemetrySummaryResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TelemetrySummaryResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TelemetrySummaryResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TelemetrySummaryResponse(
        date: mapDateTime(json, r'date', r'')!,
        deepWorkSec: mapValueOfType<int>(json, r'deep_work_sec')!,
        driftSec: mapValueOfType<int>(json, r'drift_sec')!,
        focusScore: mapValueOfType<int>(json, r'focus_score'),
        highlight: HighlightDto.fromJson(json[r'highlight']),
        highlightEndsAt: mapValueOfType<String>(json, r'highlight_ends_at'),
        highlightPlannedStart:
            mapValueOfType<String>(json, r'highlight_planned_start'),
        laser: LaserSessionDto.fromJson(json[r'laser']),
        otherSec: mapValueOfType<int>(json, r'other_sec')!,
        totalSec: mapValueOfType<int>(json, r'total_sec')!,
        workMaintenanceSec: mapValueOfType<int>(json, r'work_maintenance_sec')!,
      );
    }
    return null;
  }

  static List<TelemetrySummaryResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TelemetrySummaryResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TelemetrySummaryResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TelemetrySummaryResponse> mapFromJson(dynamic json) {
    final map = <String, TelemetrySummaryResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TelemetrySummaryResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TelemetrySummaryResponse-objects as value to a dart map
  static Map<String, List<TelemetrySummaryResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TelemetrySummaryResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TelemetrySummaryResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'deep_work_sec',
    'drift_sec',
    'other_sec',
    'total_sec',
    'work_maintenance_sec',
  };
}
