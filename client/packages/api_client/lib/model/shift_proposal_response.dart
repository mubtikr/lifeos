//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ShiftProposalResponse {
  /// Returns a new [ShiftProposalResponse] instance.
  ShiftProposalResponse({
    this.candidates = const [],
    required this.previousProposalId,
    required this.previousStatus,
    required this.proposal,
  });

  /// Ranked alternative slots for the new proposal.
  List<ScoredSlotDto> candidates;

  /// The proposal whose slot was replaced.
  String previousProposalId;

  /// Status the previous proposal moved to (`shifted`).
  String previousStatus;

  /// The new pending proposal.
  ProposalDto proposal;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShiftProposalResponse &&
          _deepEquality.equals(other.candidates, candidates) &&
          other.previousProposalId == previousProposalId &&
          other.previousStatus == previousStatus &&
          other.proposal == proposal;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (candidates.hashCode) +
      (previousProposalId.hashCode) +
      (previousStatus.hashCode) +
      (proposal.hashCode);

  @override
  String toString() =>
      'ShiftProposalResponse[candidates=$candidates, previousProposalId=$previousProposalId, previousStatus=$previousStatus, proposal=$proposal]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'candidates'] = this.candidates;
    json[r'previous_proposal_id'] = this.previousProposalId;
    json[r'previous_status'] = this.previousStatus;
    json[r'proposal'] = this.proposal;
    return json;
  }

  /// Returns a new [ShiftProposalResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ShiftProposalResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ShiftProposalResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ShiftProposalResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ShiftProposalResponse(
        candidates: ScoredSlotDto.listFromJson(json[r'candidates']),
        previousProposalId:
            mapValueOfType<String>(json, r'previous_proposal_id')!,
        previousStatus: mapValueOfType<String>(json, r'previous_status')!,
        proposal: ProposalDto.fromJson(json[r'proposal'])!,
      );
    }
    return null;
  }

  static List<ShiftProposalResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ShiftProposalResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ShiftProposalResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ShiftProposalResponse> mapFromJson(dynamic json) {
    final map = <String, ShiftProposalResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ShiftProposalResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ShiftProposalResponse-objects as value to a dart map
  static Map<String, List<ShiftProposalResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ShiftProposalResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ShiftProposalResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'candidates',
    'previous_proposal_id',
    'previous_status',
    'proposal',
  };
}
