//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SpeakerProfileRequest {
  /// Returns a new [SpeakerProfileRequest] instance.
  SpeakerProfileRequest({
    required this.encryptedVoiceprintBase64,
    required this.optIn,
  });

  /// Base64 encrypted voiceprint bytes (encrypted locally before upload).
  String encryptedVoiceprintBase64;

  /// Explicit opt-in consent.
  bool optIn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SpeakerProfileRequest &&
          other.encryptedVoiceprintBase64 == encryptedVoiceprintBase64 &&
          other.optIn == optIn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (encryptedVoiceprintBase64.hashCode) + (optIn.hashCode);

  @override
  String toString() =>
      'SpeakerProfileRequest[encryptedVoiceprintBase64=$encryptedVoiceprintBase64, optIn=$optIn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'encrypted_voiceprint_base64'] = this.encryptedVoiceprintBase64;
    json[r'opt_in'] = this.optIn;
    return json;
  }

  /// Returns a new [SpeakerProfileRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SpeakerProfileRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SpeakerProfileRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SpeakerProfileRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SpeakerProfileRequest(
        encryptedVoiceprintBase64:
            mapValueOfType<String>(json, r'encrypted_voiceprint_base64')!,
        optIn: mapValueOfType<bool>(json, r'opt_in')!,
      );
    }
    return null;
  }

  static List<SpeakerProfileRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SpeakerProfileRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SpeakerProfileRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SpeakerProfileRequest> mapFromJson(dynamic json) {
    final map = <String, SpeakerProfileRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SpeakerProfileRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SpeakerProfileRequest-objects as value to a dart map
  static Map<String, List<SpeakerProfileRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SpeakerProfileRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SpeakerProfileRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'encrypted_voiceprint_base64',
    'opt_in',
  };
}
