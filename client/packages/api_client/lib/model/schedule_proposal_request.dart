//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ScheduleProposalRequest {
  /// Returns a new [ScheduleProposalRequest] instance.
  ScheduleProposalRequest({
    required this.proposalId,
  });

  /// Approved `calendar_proposals` id.
  String proposalId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScheduleProposalRequest && other.proposalId == proposalId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (proposalId.hashCode);

  @override
  String toString() => 'ScheduleProposalRequest[proposalId=$proposalId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'proposal_id'] = this.proposalId;
    return json;
  }

  /// Returns a new [ScheduleProposalRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ScheduleProposalRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ScheduleProposalRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ScheduleProposalRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ScheduleProposalRequest(
        proposalId: mapValueOfType<String>(json, r'proposal_id')!,
      );
    }
    return null;
  }

  static List<ScheduleProposalRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ScheduleProposalRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ScheduleProposalRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ScheduleProposalRequest> mapFromJson(dynamic json) {
    final map = <String, ScheduleProposalRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ScheduleProposalRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ScheduleProposalRequest-objects as value to a dart map
  static Map<String, List<ScheduleProposalRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ScheduleProposalRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ScheduleProposalRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'proposal_id',
  };
}
