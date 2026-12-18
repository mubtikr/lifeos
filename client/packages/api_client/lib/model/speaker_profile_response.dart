//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SpeakerProfileResponse {
  /// Returns a new [SpeakerProfileResponse] instance.
  SpeakerProfileResponse({
    required this.localOnly,
    required this.speakerProfileId,
  });

  /// Always true when stored.
  bool localOnly;

  /// Speaker profile id.
  String speakerProfileId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpeakerProfileResponse &&
          other.localOnly == localOnly &&
          other.speakerProfileId == speakerProfileId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (localOnly.hashCode) + (speakerProfileId.hashCode);

  @override
  String toString() =>
      'SpeakerProfileResponse[localOnly=$localOnly, speakerProfileId=$speakerProfileId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'local_only'] = this.localOnly;
    json[r'speaker_profile_id'] = this.speakerProfileId;
    return json;
  }

  /// Returns a new [SpeakerProfileResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SpeakerProfileResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SpeakerProfileResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SpeakerProfileResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SpeakerProfileResponse(
        localOnly: mapValueOfType<bool>(json, r'local_only')!,
        speakerProfileId: mapValueOfType<String>(json, r'speaker_profile_id')!,
      );
    }
    return null;
  }

  static List<SpeakerProfileResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SpeakerProfileResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SpeakerProfileResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SpeakerProfileResponse> mapFromJson(dynamic json) {
    final map = <String, SpeakerProfileResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SpeakerProfileResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SpeakerProfileResponse-objects as value to a dart map
  static Map<String, List<SpeakerProfileResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SpeakerProfileResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SpeakerProfileResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'local_only',
    'speaker_profile_id',
  };
}
