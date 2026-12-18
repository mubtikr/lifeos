//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SensoryPreferencesDto {
  /// Returns a new [SensoryPreferencesDto] instance.
  SensoryPreferencesDto({
    required this.listeningPaused,
    required this.policy,
    required this.retentionMode,
  });

  /// Global Pause Listening flag.
  bool listeningPaused;

  /// Sanctuary policy.
  SanctuaryPolicyDto policy;

  /// Retention badge mode (always `zero_raw_audio`).
  String retentionMode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SensoryPreferencesDto &&
          other.listeningPaused == listeningPaused &&
          other.policy == policy &&
          other.retentionMode == retentionMode;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (listeningPaused.hashCode) + (policy.hashCode) + (retentionMode.hashCode);

  @override
  String toString() =>
      'SensoryPreferencesDto[listeningPaused=$listeningPaused, policy=$policy, retentionMode=$retentionMode]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'listening_paused'] = this.listeningPaused;
    json[r'policy'] = this.policy;
    json[r'retention_mode'] = this.retentionMode;
    return json;
  }

  /// Returns a new [SensoryPreferencesDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SensoryPreferencesDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SensoryPreferencesDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SensoryPreferencesDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SensoryPreferencesDto(
        listeningPaused: mapValueOfType<bool>(json, r'listening_paused')!,
        policy: SanctuaryPolicyDto.fromJson(json[r'policy'])!,
        retentionMode: mapValueOfType<String>(json, r'retention_mode')!,
      );
    }
    return null;
  }

  static List<SensoryPreferencesDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SensoryPreferencesDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SensoryPreferencesDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SensoryPreferencesDto> mapFromJson(dynamic json) {
    final map = <String, SensoryPreferencesDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SensoryPreferencesDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SensoryPreferencesDto-objects as value to a dart map
  static Map<String, List<SensoryPreferencesDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SensoryPreferencesDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SensoryPreferencesDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'listening_paused',
    'policy',
    'retention_mode',
  };
}
