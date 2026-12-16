//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StackProposalDto {
  /// Returns a new [StackProposalDto] instance.
  StackProposalDto({
    required this.name,
    required this.proposedAnchor,
    this.proposedTime,
    required this.rationale,
    required this.regimenId,
  });

  /// Human label.
  String name;

  /// Proposed anchor.
  String proposedAnchor;

  /// Proposed instant when clock-bound.
  String? proposedTime;

  /// Rationale.
  String rationale;

  /// Regimen being proposed.
  String regimenId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StackProposalDto &&
          other.name == name &&
          other.proposedAnchor == proposedAnchor &&
          other.proposedTime == proposedTime &&
          other.rationale == rationale &&
          other.regimenId == regimenId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) +
      (proposedAnchor.hashCode) +
      (proposedTime == null ? 0 : proposedTime!.hashCode) +
      (rationale.hashCode) +
      (regimenId.hashCode);

  @override
  String toString() =>
      'StackProposalDto[name=$name, proposedAnchor=$proposedAnchor, proposedTime=$proposedTime, rationale=$rationale, regimenId=$regimenId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    json[r'proposed_anchor'] = this.proposedAnchor;
    if (this.proposedTime != null) {
      json[r'proposed_time'] = this.proposedTime;
    } else {
      json[r'proposed_time'] = null;
    }
    json[r'rationale'] = this.rationale;
    json[r'regimen_id'] = this.regimenId;
    return json;
  }

  /// Returns a new [StackProposalDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StackProposalDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "StackProposalDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "StackProposalDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return StackProposalDto(
        name: mapValueOfType<String>(json, r'name')!,
        proposedAnchor: mapValueOfType<String>(json, r'proposed_anchor')!,
        proposedTime: mapValueOfType<String>(json, r'proposed_time'),
        rationale: mapValueOfType<String>(json, r'rationale')!,
        regimenId: mapValueOfType<String>(json, r'regimen_id')!,
      );
    }
    return null;
  }

  static List<StackProposalDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StackProposalDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StackProposalDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StackProposalDto> mapFromJson(dynamic json) {
    final map = <String, StackProposalDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StackProposalDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StackProposalDto-objects as value to a dart map
  static Map<String, List<StackProposalDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StackProposalDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StackProposalDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'proposed_anchor',
    'rationale',
    'regimen_id',
  };
}
