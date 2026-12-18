//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IngestOutcomeDto {
  /// Returns a new [IngestOutcomeDto] instance.
  IngestOutcomeDto({
    this.commitmentIds = const [],
    required this.droppedInRam,
    required this.duplicate,
    required this.keptUtterances,
    required this.listeningPaused,
    this.proposalIds = const [],
    required this.rawAudioBytesWiped,
    required this.rawAudioPurgedAt,
    this.sessionId,
    required this.status,
    required this.system2TokensSpent,
    this.transcriptId,
    this.voiceCommand,
  });

  /// Created commitment ids.
  List<String> commitmentIds;

  /// Utterances dropped in RAM.
  ///
  /// Minimum value: 0
  int droppedInRam;

  /// True when this sequence id was already processed.
  bool duplicate;

  /// Utterances kept for memory.
  ///
  /// Minimum value: 0
  int keptUtterances;

  /// Whether listening is paused.
  bool listeningPaused;

  /// Created proposal ids.
  List<String> proposalIds;

  /// Raw audio bytes wiped.
  ///
  /// Minimum value: 0
  int rawAudioBytesWiped;

  /// Purge instant.
  DateTime rawAudioPurgedAt;

  /// Ambient session id.
  String? sessionId;

  /// Outcome status.
  String status;

  /// System 2 tokens spent.
  ///
  /// Minimum value: 0
  int system2TokensSpent;

  /// Meeting transcript id.
  String? transcriptId;

  /// Voice command handled, when any.
  String? voiceCommand;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IngestOutcomeDto &&
          _deepEquality.equals(other.commitmentIds, commitmentIds) &&
          other.droppedInRam == droppedInRam &&
          other.duplicate == duplicate &&
          other.keptUtterances == keptUtterances &&
          other.listeningPaused == listeningPaused &&
          _deepEquality.equals(other.proposalIds, proposalIds) &&
          other.rawAudioBytesWiped == rawAudioBytesWiped &&
          other.rawAudioPurgedAt == rawAudioPurgedAt &&
          other.sessionId == sessionId &&
          other.status == status &&
          other.system2TokensSpent == system2TokensSpent &&
          other.transcriptId == transcriptId &&
          other.voiceCommand == voiceCommand;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (commitmentIds.hashCode) +
      (droppedInRam.hashCode) +
      (duplicate.hashCode) +
      (keptUtterances.hashCode) +
      (listeningPaused.hashCode) +
      (proposalIds.hashCode) +
      (rawAudioBytesWiped.hashCode) +
      (rawAudioPurgedAt.hashCode) +
      (sessionId == null ? 0 : sessionId!.hashCode) +
      (status.hashCode) +
      (system2TokensSpent.hashCode) +
      (transcriptId == null ? 0 : transcriptId!.hashCode) +
      (voiceCommand == null ? 0 : voiceCommand!.hashCode);

  @override
  String toString() =>
      'IngestOutcomeDto[commitmentIds=$commitmentIds, droppedInRam=$droppedInRam, duplicate=$duplicate, keptUtterances=$keptUtterances, listeningPaused=$listeningPaused, proposalIds=$proposalIds, rawAudioBytesWiped=$rawAudioBytesWiped, rawAudioPurgedAt=$rawAudioPurgedAt, sessionId=$sessionId, status=$status, system2TokensSpent=$system2TokensSpent, transcriptId=$transcriptId, voiceCommand=$voiceCommand]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'commitment_ids'] = this.commitmentIds;
    json[r'dropped_in_ram'] = this.droppedInRam;
    json[r'duplicate'] = this.duplicate;
    json[r'kept_utterances'] = this.keptUtterances;
    json[r'listening_paused'] = this.listeningPaused;
    json[r'proposal_ids'] = this.proposalIds;
    json[r'raw_audio_bytes_wiped'] = this.rawAudioBytesWiped;
    json[r'raw_audio_purged_at'] =
        this.rawAudioPurgedAt.toUtc().toIso8601String();
    if (this.sessionId != null) {
      json[r'session_id'] = this.sessionId;
    } else {
      json[r'session_id'] = null;
    }
    json[r'status'] = this.status;
    json[r'system2_tokens_spent'] = this.system2TokensSpent;
    if (this.transcriptId != null) {
      json[r'transcript_id'] = this.transcriptId;
    } else {
      json[r'transcript_id'] = null;
    }
    if (this.voiceCommand != null) {
      json[r'voice_command'] = this.voiceCommand;
    } else {
      json[r'voice_command'] = null;
    }
    return json;
  }

  /// Returns a new [IngestOutcomeDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IngestOutcomeDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "IngestOutcomeDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "IngestOutcomeDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return IngestOutcomeDto(
        commitmentIds: json[r'commitment_ids'] is Iterable
            ? (json[r'commitment_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        droppedInRam: mapValueOfType<int>(json, r'dropped_in_ram')!,
        duplicate: mapValueOfType<bool>(json, r'duplicate')!,
        keptUtterances: mapValueOfType<int>(json, r'kept_utterances')!,
        listeningPaused: mapValueOfType<bool>(json, r'listening_paused')!,
        proposalIds: json[r'proposal_ids'] is Iterable
            ? (json[r'proposal_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        rawAudioBytesWiped:
            mapValueOfType<int>(json, r'raw_audio_bytes_wiped')!,
        rawAudioPurgedAt: mapDateTime(json, r'raw_audio_purged_at', r'')!,
        sessionId: mapValueOfType<String>(json, r'session_id'),
        status: mapValueOfType<String>(json, r'status')!,
        system2TokensSpent: mapValueOfType<int>(json, r'system2_tokens_spent')!,
        transcriptId: mapValueOfType<String>(json, r'transcript_id'),
        voiceCommand: mapValueOfType<String>(json, r'voice_command'),
      );
    }
    return null;
  }

  static List<IngestOutcomeDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IngestOutcomeDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IngestOutcomeDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IngestOutcomeDto> mapFromJson(dynamic json) {
    final map = <String, IngestOutcomeDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IngestOutcomeDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IngestOutcomeDto-objects as value to a dart map
  static Map<String, List<IngestOutcomeDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IngestOutcomeDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IngestOutcomeDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'commitment_ids',
    'dropped_in_ram',
    'duplicate',
    'kept_utterances',
    'listening_paused',
    'proposal_ids',
    'raw_audio_bytes_wiped',
    'raw_audio_purged_at',
    'status',
    'system2_tokens_spent',
  };
}
