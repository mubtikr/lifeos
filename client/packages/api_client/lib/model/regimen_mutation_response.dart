//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegimenMutationResponse {
  /// Returns a new [RegimenMutationResponse] instance.
  RegimenMutationResponse({
    required this.disclaimer,
    this.proposals = const [],
    required this.regimen,
    this.warnings = const [],
  });

  /// Mandatory disclaimer.
  String disclaimer;

  /// Proposed safe stack.
  List<StackProposalDto> proposals;

  /// Stored regimen.
  RegimenDto regimen;

  /// Conflicts involving this regimen.
  List<InteractionWarningDto> warnings;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegimenMutationResponse &&
          other.disclaimer == disclaimer &&
          _deepEquality.equals(other.proposals, proposals) &&
          other.regimen == regimen &&
          _deepEquality.equals(other.warnings, warnings);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (disclaimer.hashCode) +
      (proposals.hashCode) +
      (regimen.hashCode) +
      (warnings.hashCode);

  @override
  String toString() =>
      'RegimenMutationResponse[disclaimer=$disclaimer, proposals=$proposals, regimen=$regimen, warnings=$warnings]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'disclaimer'] = this.disclaimer;
    json[r'proposals'] = this.proposals;
    json[r'regimen'] = this.regimen;
    json[r'warnings'] = this.warnings;
    return json;
  }

  /// Returns a new [RegimenMutationResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegimenMutationResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RegimenMutationResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RegimenMutationResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RegimenMutationResponse(
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
        proposals: StackProposalDto.listFromJson(json[r'proposals']),
        regimen: RegimenDto.fromJson(json[r'regimen'])!,
        warnings: InteractionWarningDto.listFromJson(json[r'warnings']),
      );
    }
    return null;
  }

  static List<RegimenMutationResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RegimenMutationResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegimenMutationResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegimenMutationResponse> mapFromJson(dynamic json) {
    final map = <String, RegimenMutationResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegimenMutationResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegimenMutationResponse-objects as value to a dart map
  static Map<String, List<RegimenMutationResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RegimenMutationResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegimenMutationResponse.listFromJson(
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
    'proposals',
    'regimen',
    'warnings',
  };
}
