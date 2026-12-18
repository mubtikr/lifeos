//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IngestUtteranceDto {
  /// Returns a new [IngestUtteranceDto] instance.
  IngestUtteranceDto({
    this.activeMeetingTitle,
    this.capturedAt,
    this.liveWhisperUrgency,
    this.prayerOrPrivateZone,
    required this.sequenceId,
    this.sourceModality,
    this.speakerRoleOrId,
    required this.text,
    this.visualSceneTags = const [],
  });

  /// Active meeting title reported by Schema #5.
  String? activeMeetingTitle;

  /// Capture timestamp.
  DateTime? capturedAt;

  /// Urgency hint.
  ///
  /// Minimum value: 0
  int? liveWhisperUrgency;

  /// Client-side prayer/private-zone flag.
  bool? prayerOrPrivateZone;

  /// Per-utterance sequence id.
  String sequenceId;

  /// Source modality reported by Schema #5.
  String? sourceModality;

  /// Speaker role or diarized id.
  String? speakerRoleOrId;

  /// Bilingual transcript text.
  String text;

  /// Visual scene tags.
  List<String> visualSceneTags;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IngestUtteranceDto &&
          other.activeMeetingTitle == activeMeetingTitle &&
          other.capturedAt == capturedAt &&
          other.liveWhisperUrgency == liveWhisperUrgency &&
          other.prayerOrPrivateZone == prayerOrPrivateZone &&
          other.sequenceId == sequenceId &&
          other.sourceModality == sourceModality &&
          other.speakerRoleOrId == speakerRoleOrId &&
          other.text == text &&
          _deepEquality.equals(other.visualSceneTags, visualSceneTags);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (activeMeetingTitle == null ? 0 : activeMeetingTitle!.hashCode) +
      (capturedAt == null ? 0 : capturedAt!.hashCode) +
      (liveWhisperUrgency == null ? 0 : liveWhisperUrgency!.hashCode) +
      (prayerOrPrivateZone == null ? 0 : prayerOrPrivateZone!.hashCode) +
      (sequenceId.hashCode) +
      (sourceModality == null ? 0 : sourceModality!.hashCode) +
      (speakerRoleOrId == null ? 0 : speakerRoleOrId!.hashCode) +
      (text.hashCode) +
      (visualSceneTags.hashCode);

  @override
  String toString() =>
      'IngestUtteranceDto[activeMeetingTitle=$activeMeetingTitle, capturedAt=$capturedAt, liveWhisperUrgency=$liveWhisperUrgency, prayerOrPrivateZone=$prayerOrPrivateZone, sequenceId=$sequenceId, sourceModality=$sourceModality, speakerRoleOrId=$speakerRoleOrId, text=$text, visualSceneTags=$visualSceneTags]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.activeMeetingTitle != null) {
      json[r'active_meeting_title'] = this.activeMeetingTitle;
    } else {
      json[r'active_meeting_title'] = null;
    }
    if (this.capturedAt != null) {
      json[r'captured_at'] = this.capturedAt!.toUtc().toIso8601String();
    } else {
      json[r'captured_at'] = null;
    }
    if (this.liveWhisperUrgency != null) {
      json[r'live_whisper_urgency'] = this.liveWhisperUrgency;
    } else {
      json[r'live_whisper_urgency'] = null;
    }
    if (this.prayerOrPrivateZone != null) {
      json[r'prayer_or_private_zone'] = this.prayerOrPrivateZone;
    } else {
      json[r'prayer_or_private_zone'] = null;
    }
    json[r'sequence_id'] = this.sequenceId;
    if (this.sourceModality != null) {
      json[r'source_modality'] = this.sourceModality;
    } else {
      json[r'source_modality'] = null;
    }
    if (this.speakerRoleOrId != null) {
      json[r'speaker_role_or_id'] = this.speakerRoleOrId;
    } else {
      json[r'speaker_role_or_id'] = null;
    }
    json[r'text'] = this.text;
    json[r'visual_scene_tags'] = this.visualSceneTags;
    return json;
  }

  /// Returns a new [IngestUtteranceDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IngestUtteranceDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "IngestUtteranceDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "IngestUtteranceDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return IngestUtteranceDto(
        activeMeetingTitle:
            mapValueOfType<String>(json, r'active_meeting_title'),
        capturedAt: mapDateTime(json, r'captured_at', r''),
        liveWhisperUrgency: mapValueOfType<int>(json, r'live_whisper_urgency'),
        prayerOrPrivateZone:
            mapValueOfType<bool>(json, r'prayer_or_private_zone'),
        sequenceId: mapValueOfType<String>(json, r'sequence_id')!,
        sourceModality: mapValueOfType<String>(json, r'source_modality'),
        speakerRoleOrId: mapValueOfType<String>(json, r'speaker_role_or_id'),
        text: mapValueOfType<String>(json, r'text')!,
        visualSceneTags: json[r'visual_scene_tags'] is Iterable
            ? (json[r'visual_scene_tags'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<IngestUtteranceDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IngestUtteranceDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IngestUtteranceDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IngestUtteranceDto> mapFromJson(dynamic json) {
    final map = <String, IngestUtteranceDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IngestUtteranceDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IngestUtteranceDto-objects as value to a dart map
  static Map<String, List<IngestUtteranceDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IngestUtteranceDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IngestUtteranceDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'sequence_id',
    'text',
  };
}
