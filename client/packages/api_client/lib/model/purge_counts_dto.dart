//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PurgeCountsDto {
  /// Returns a new [PurgeCountsDto] instance.
  PurgeCountsDto({
    required this.commitmentsWiped,
    required this.eventsWiped,
    required this.factsWiped,
    required this.rawAudioBytesWiped,
    required this.transcriptsWiped,
  });

  /// Commitments wiped.
  ///
  /// Minimum value: 0
  int commitmentsWiped;

  /// Ingest events wiped.
  ///
  /// Minimum value: 0
  int eventsWiped;

  /// Memory facts wiped.
  ///
  /// Minimum value: 0
  int factsWiped;

  /// Raw audio bytes wiped.
  ///
  /// Minimum value: 0
  int rawAudioBytesWiped;

  /// Transcripts wiped.
  ///
  /// Minimum value: 0
  int transcriptsWiped;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PurgeCountsDto &&
          other.commitmentsWiped == commitmentsWiped &&
          other.eventsWiped == eventsWiped &&
          other.factsWiped == factsWiped &&
          other.rawAudioBytesWiped == rawAudioBytesWiped &&
          other.transcriptsWiped == transcriptsWiped;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (commitmentsWiped.hashCode) +
      (eventsWiped.hashCode) +
      (factsWiped.hashCode) +
      (rawAudioBytesWiped.hashCode) +
      (transcriptsWiped.hashCode);

  @override
  String toString() =>
      'PurgeCountsDto[commitmentsWiped=$commitmentsWiped, eventsWiped=$eventsWiped, factsWiped=$factsWiped, rawAudioBytesWiped=$rawAudioBytesWiped, transcriptsWiped=$transcriptsWiped]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'commitments_wiped'] = this.commitmentsWiped;
    json[r'events_wiped'] = this.eventsWiped;
    json[r'facts_wiped'] = this.factsWiped;
    json[r'raw_audio_bytes_wiped'] = this.rawAudioBytesWiped;
    json[r'transcripts_wiped'] = this.transcriptsWiped;
    return json;
  }

  /// Returns a new [PurgeCountsDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PurgeCountsDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PurgeCountsDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PurgeCountsDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PurgeCountsDto(
        commitmentsWiped: mapValueOfType<int>(json, r'commitments_wiped')!,
        eventsWiped: mapValueOfType<int>(json, r'events_wiped')!,
        factsWiped: mapValueOfType<int>(json, r'facts_wiped')!,
        rawAudioBytesWiped:
            mapValueOfType<int>(json, r'raw_audio_bytes_wiped')!,
        transcriptsWiped: mapValueOfType<int>(json, r'transcripts_wiped')!,
      );
    }
    return null;
  }

  static List<PurgeCountsDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PurgeCountsDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PurgeCountsDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PurgeCountsDto> mapFromJson(dynamic json) {
    final map = <String, PurgeCountsDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PurgeCountsDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PurgeCountsDto-objects as value to a dart map
  static Map<String, List<PurgeCountsDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PurgeCountsDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PurgeCountsDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'commitments_wiped',
    'events_wiped',
    'facts_wiped',
    'raw_audio_bytes_wiped',
    'transcripts_wiped',
  };
}
