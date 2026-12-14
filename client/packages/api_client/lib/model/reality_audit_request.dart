//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RealityAuditRequest {
  /// Returns a new [RealityAuditRequest] instance.
  RealityAuditRequest({
    required this.baselinePhysiologyHours,
    required this.commuteHours,
    this.fixedJobSchedule,
    this.healthBaseline,
    required this.jobHours,
    this.nonNegotiables = const [],
    required this.nonNegotiablesHours,
    required this.sleepHours,
  });

  /// Baseline physiology hours.
  String baselinePhysiologyHours;

  /// Weekly commute hours.
  String commuteHours;

  /// Free-text fixed job schedule.
  String? fixedJobSchedule;

  /// Free-text health baseline.
  String? healthBaseline;

  /// Fixed day-job hours.
  String jobHours;

  /// Free-text non-negotiable anchors.
  List<String> nonNegotiables;

  /// Anchored non-negotiable hours (recorded, not in the formula).
  String nonNegotiablesHours;

  /// Average weekly sleep hours, decimal string.
  String sleepHours;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RealityAuditRequest &&
          other.baselinePhysiologyHours == baselinePhysiologyHours &&
          other.commuteHours == commuteHours &&
          other.fixedJobSchedule == fixedJobSchedule &&
          other.healthBaseline == healthBaseline &&
          other.jobHours == jobHours &&
          _deepEquality.equals(other.nonNegotiables, nonNegotiables) &&
          other.nonNegotiablesHours == nonNegotiablesHours &&
          other.sleepHours == sleepHours;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (baselinePhysiologyHours.hashCode) +
      (commuteHours.hashCode) +
      (fixedJobSchedule == null ? 0 : fixedJobSchedule!.hashCode) +
      (healthBaseline == null ? 0 : healthBaseline!.hashCode) +
      (jobHours.hashCode) +
      (nonNegotiables.hashCode) +
      (nonNegotiablesHours.hashCode) +
      (sleepHours.hashCode);

  @override
  String toString() =>
      'RealityAuditRequest[baselinePhysiologyHours=$baselinePhysiologyHours, commuteHours=$commuteHours, fixedJobSchedule=$fixedJobSchedule, healthBaseline=$healthBaseline, jobHours=$jobHours, nonNegotiables=$nonNegotiables, nonNegotiablesHours=$nonNegotiablesHours, sleepHours=$sleepHours]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'baseline_physiology_hours'] = this.baselinePhysiologyHours;
    json[r'commute_hours'] = this.commuteHours;
    if (this.fixedJobSchedule != null) {
      json[r'fixed_job_schedule'] = this.fixedJobSchedule;
    } else {
      json[r'fixed_job_schedule'] = null;
    }
    if (this.healthBaseline != null) {
      json[r'health_baseline'] = this.healthBaseline;
    } else {
      json[r'health_baseline'] = null;
    }
    json[r'job_hours'] = this.jobHours;
    json[r'non_negotiables'] = this.nonNegotiables;
    json[r'non_negotiables_hours'] = this.nonNegotiablesHours;
    json[r'sleep_hours'] = this.sleepHours;
    return json;
  }

  /// Returns a new [RealityAuditRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RealityAuditRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RealityAuditRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RealityAuditRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RealityAuditRequest(
        baselinePhysiologyHours:
            mapValueOfType<String>(json, r'baseline_physiology_hours')!,
        commuteHours: mapValueOfType<String>(json, r'commute_hours')!,
        fixedJobSchedule: mapValueOfType<String>(json, r'fixed_job_schedule'),
        healthBaseline: mapValueOfType<String>(json, r'health_baseline'),
        jobHours: mapValueOfType<String>(json, r'job_hours')!,
        nonNegotiables: json[r'non_negotiables'] is Iterable
            ? (json[r'non_negotiables'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        nonNegotiablesHours:
            mapValueOfType<String>(json, r'non_negotiables_hours')!,
        sleepHours: mapValueOfType<String>(json, r'sleep_hours')!,
      );
    }
    return null;
  }

  static List<RealityAuditRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RealityAuditRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RealityAuditRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RealityAuditRequest> mapFromJson(dynamic json) {
    final map = <String, RealityAuditRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RealityAuditRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RealityAuditRequest-objects as value to a dart map
  static Map<String, List<RealityAuditRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RealityAuditRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RealityAuditRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'baseline_physiology_hours',
    'commute_hours',
    'job_hours',
    'non_negotiables_hours',
    'sleep_hours',
  };
}
