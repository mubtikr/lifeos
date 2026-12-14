//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ProfileDto {
  /// Returns a new [ProfileDto] instance.
  ProfileDto({
    this.activeSeasonName,
    this.antiVisionNarrative,
    this.chronotypePreset,
    required this.id,
    this.identityStatements = const [],
    required this.realityAudit,
    required this.updatedAt,
    required this.vision3yr,
  });

  /// The Active Season name.
  String? activeSeasonName;

  /// The failure trajectory narrative.
  String? antiVisionNarrative;

  /// The chronotype preset wire value.
  String? chronotypePreset;

  /// Primary key.
  String id;

  /// Identity invariants.
  List<String> identityStatements;

  /// The audited Stage 2 reality.
  Object realityAudit;

  /// Last write time (RFC 3339).
  String updatedAt;

  /// The 3-Year Vision keyed by pillar.
  Object vision3yr;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileDto &&
          other.activeSeasonName == activeSeasonName &&
          other.antiVisionNarrative == antiVisionNarrative &&
          other.chronotypePreset == chronotypePreset &&
          other.id == id &&
          _deepEquality.equals(other.identityStatements, identityStatements) &&
          other.realityAudit == realityAudit &&
          other.updatedAt == updatedAt &&
          other.vision3yr == vision3yr;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (activeSeasonName == null ? 0 : activeSeasonName!.hashCode) +
      (antiVisionNarrative == null ? 0 : antiVisionNarrative!.hashCode) +
      (chronotypePreset == null ? 0 : chronotypePreset!.hashCode) +
      (id.hashCode) +
      (identityStatements.hashCode) +
      (realityAudit.hashCode) +
      (updatedAt.hashCode) +
      (vision3yr.hashCode);

  @override
  String toString() =>
      'ProfileDto[activeSeasonName=$activeSeasonName, antiVisionNarrative=$antiVisionNarrative, chronotypePreset=$chronotypePreset, id=$id, identityStatements=$identityStatements, realityAudit=$realityAudit, updatedAt=$updatedAt, vision3yr=$vision3yr]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.activeSeasonName != null) {
      json[r'active_season_name'] = this.activeSeasonName;
    } else {
      json[r'active_season_name'] = null;
    }
    if (this.antiVisionNarrative != null) {
      json[r'anti_vision_narrative'] = this.antiVisionNarrative;
    } else {
      json[r'anti_vision_narrative'] = null;
    }
    if (this.chronotypePreset != null) {
      json[r'chronotype_preset'] = this.chronotypePreset;
    } else {
      json[r'chronotype_preset'] = null;
    }
    json[r'id'] = this.id;
    json[r'identity_statements'] = this.identityStatements;
    json[r'reality_audit'] = this.realityAudit;
    json[r'updated_at'] = this.updatedAt;
    json[r'vision_3yr'] = this.vision3yr;
    return json;
  }

  /// Returns a new [ProfileDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ProfileDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ProfileDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ProfileDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ProfileDto(
        activeSeasonName: mapValueOfType<String>(json, r'active_season_name'),
        antiVisionNarrative:
            mapValueOfType<String>(json, r'anti_vision_narrative'),
        chronotypePreset: mapValueOfType<String>(json, r'chronotype_preset'),
        id: mapValueOfType<String>(json, r'id')!,
        identityStatements: json[r'identity_statements'] is Iterable
            ? (json[r'identity_statements'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        realityAudit: mapValueOfType<Object>(json, r'reality_audit')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
        vision3yr: mapValueOfType<Object>(json, r'vision_3yr')!,
      );
    }
    return null;
  }

  static List<ProfileDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ProfileDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProfileDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ProfileDto> mapFromJson(dynamic json) {
    final map = <String, ProfileDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ProfileDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ProfileDto-objects as value to a dart map
  static Map<String, List<ProfileDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ProfileDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ProfileDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'identity_statements',
    'reality_audit',
    'updated_at',
    'vision_3yr',
  };
}
