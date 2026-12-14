//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PutProfileRequest {
  /// Returns a new [PutProfileRequest] instance.
  PutProfileRequest({
    this.activeSeasonName,
    required this.antiVisionNarrative,
    this.chronotypePreset,
    this.identityStatements = const [],
    required this.realityAudit,
    this.vision = const [],
  });

  /// The Active Season, once Stage 3 has named it.
  String? activeSeasonName;

  /// The Anti-Vision narrative.
  String antiVisionNarrative;

  /// `post_fajr`, `mid_morning` or `evening`.
  String? chronotypePreset;

  /// Identity invariants.
  List<String> identityStatements;

  /// The Stage 2 reality audit.
  RealityAuditRequest realityAudit;

  /// The 3-Year Vision, one entry per pillar.
  List<PillarVisionRequest> vision;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PutProfileRequest &&
          other.activeSeasonName == activeSeasonName &&
          other.antiVisionNarrative == antiVisionNarrative &&
          other.chronotypePreset == chronotypePreset &&
          _deepEquality.equals(other.identityStatements, identityStatements) &&
          other.realityAudit == realityAudit &&
          _deepEquality.equals(other.vision, vision);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (activeSeasonName == null ? 0 : activeSeasonName!.hashCode) +
      (antiVisionNarrative.hashCode) +
      (chronotypePreset == null ? 0 : chronotypePreset!.hashCode) +
      (identityStatements.hashCode) +
      (realityAudit.hashCode) +
      (vision.hashCode);

  @override
  String toString() =>
      'PutProfileRequest[activeSeasonName=$activeSeasonName, antiVisionNarrative=$antiVisionNarrative, chronotypePreset=$chronotypePreset, identityStatements=$identityStatements, realityAudit=$realityAudit, vision=$vision]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.activeSeasonName != null) {
      json[r'active_season_name'] = this.activeSeasonName;
    } else {
      json[r'active_season_name'] = null;
    }
    json[r'anti_vision_narrative'] = this.antiVisionNarrative;
    if (this.chronotypePreset != null) {
      json[r'chronotype_preset'] = this.chronotypePreset;
    } else {
      json[r'chronotype_preset'] = null;
    }
    json[r'identity_statements'] = this.identityStatements;
    json[r'reality_audit'] = this.realityAudit;
    json[r'vision'] = this.vision;
    return json;
  }

  /// Returns a new [PutProfileRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PutProfileRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PutProfileRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PutProfileRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PutProfileRequest(
        activeSeasonName: mapValueOfType<String>(json, r'active_season_name'),
        antiVisionNarrative:
            mapValueOfType<String>(json, r'anti_vision_narrative')!,
        chronotypePreset: mapValueOfType<String>(json, r'chronotype_preset'),
        identityStatements: json[r'identity_statements'] is Iterable
            ? (json[r'identity_statements'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        realityAudit: RealityAuditRequest.fromJson(json[r'reality_audit'])!,
        vision: PillarVisionRequest.listFromJson(json[r'vision']),
      );
    }
    return null;
  }

  static List<PutProfileRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PutProfileRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PutProfileRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PutProfileRequest> mapFromJson(dynamic json) {
    final map = <String, PutProfileRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PutProfileRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PutProfileRequest-objects as value to a dart map
  static Map<String, List<PutProfileRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PutProfileRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PutProfileRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'anti_vision_narrative',
    'reality_audit',
    'vision',
  };
}
