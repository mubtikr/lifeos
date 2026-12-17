//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ProposeProposalRequest {
  /// Returns a new [ProposeProposalRequest] instance.
  ProposeProposalRequest({
    required this.cognitiveProfile,
    this.durationMinutes,
    this.goalImpact,
    this.pillar,
    required this.sourceModule,
    required this.title,
  });

  /// One of `deep_creative`, `operational_work`, `light_admin`, `physical_errand`, `social_relational`.
  String cognitiveProfile;

  /// Action duration in minutes (15-minute multiple, 15..=480; default 60).
  ///
  /// Minimum value: 0
  int? durationMinutes;

  /// Optional GoalImpact as an exact decimal string (0.1–1.0).
  String? goalImpact;

  /// Optional pillar key (`deen`, `business`, `career`, `health`, `finance`, `family`, `growth`).
  String? pillar;

  /// Module that produced the action (e.g. `time_focus`, `finance_assets`).
  String sourceModule;

  /// Action title shown on the Schedule Proposal Card.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProposeProposalRequest &&
          other.cognitiveProfile == cognitiveProfile &&
          other.durationMinutes == durationMinutes &&
          other.goalImpact == goalImpact &&
          other.pillar == pillar &&
          other.sourceModule == sourceModule &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (cognitiveProfile.hashCode) +
      (durationMinutes == null ? 0 : durationMinutes!.hashCode) +
      (goalImpact == null ? 0 : goalImpact!.hashCode) +
      (pillar == null ? 0 : pillar!.hashCode) +
      (sourceModule.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'ProposeProposalRequest[cognitiveProfile=$cognitiveProfile, durationMinutes=$durationMinutes, goalImpact=$goalImpact, pillar=$pillar, sourceModule=$sourceModule, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'cognitive_profile'] = this.cognitiveProfile;
    if (this.durationMinutes != null) {
      json[r'duration_minutes'] = this.durationMinutes;
    } else {
      json[r'duration_minutes'] = null;
    }
    if (this.goalImpact != null) {
      json[r'goal_impact'] = this.goalImpact;
    } else {
      json[r'goal_impact'] = null;
    }
    if (this.pillar != null) {
      json[r'pillar'] = this.pillar;
    } else {
      json[r'pillar'] = null;
    }
    json[r'source_module'] = this.sourceModule;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [ProposeProposalRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ProposeProposalRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ProposeProposalRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ProposeProposalRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ProposeProposalRequest(
        cognitiveProfile: mapValueOfType<String>(json, r'cognitive_profile')!,
        durationMinutes: mapValueOfType<int>(json, r'duration_minutes'),
        goalImpact: mapValueOfType<String>(json, r'goal_impact'),
        pillar: mapValueOfType<String>(json, r'pillar'),
        sourceModule: mapValueOfType<String>(json, r'source_module')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<ProposeProposalRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ProposeProposalRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProposeProposalRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ProposeProposalRequest> mapFromJson(dynamic json) {
    final map = <String, ProposeProposalRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ProposeProposalRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ProposeProposalRequest-objects as value to a dart map
  static Map<String, List<ProposeProposalRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ProposeProposalRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ProposeProposalRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'cognitive_profile',
    'source_module',
    'title',
  };
}
