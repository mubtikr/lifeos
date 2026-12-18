//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IngestRequest {
  /// Returns a new [IngestRequest] instance.
  IngestRequest({
    this.audioChunksBase64 = const [],
    required this.deviceId,
    this.meetingTitle,
    this.room,
    required this.sequenceId,
    this.utterances = const [],
  });

  /// Ephemeral base64-encoded audio chunks (purged post-distillation).
  List<String> audioChunksBase64;

  /// Target sensory node id.
  String deviceId;

  /// Optional meeting title.
  String? meetingTitle;

  /// Optional room name for private-room muting.
  String? room;

  /// Idempotent sequence id.
  String sequenceId;

  /// Transcript utterances.
  List<IngestUtteranceDto> utterances;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IngestRequest &&
          _deepEquality.equals(other.audioChunksBase64, audioChunksBase64) &&
          other.deviceId == deviceId &&
          other.meetingTitle == meetingTitle &&
          other.room == room &&
          other.sequenceId == sequenceId &&
          _deepEquality.equals(other.utterances, utterances);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (audioChunksBase64.hashCode) +
      (deviceId.hashCode) +
      (meetingTitle == null ? 0 : meetingTitle!.hashCode) +
      (room == null ? 0 : room!.hashCode) +
      (sequenceId.hashCode) +
      (utterances.hashCode);

  @override
  String toString() =>
      'IngestRequest[audioChunksBase64=$audioChunksBase64, deviceId=$deviceId, meetingTitle=$meetingTitle, room=$room, sequenceId=$sequenceId, utterances=$utterances]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'audio_chunks_base64'] = this.audioChunksBase64;
    json[r'device_id'] = this.deviceId;
    if (this.meetingTitle != null) {
      json[r'meeting_title'] = this.meetingTitle;
    } else {
      json[r'meeting_title'] = null;
    }
    if (this.room != null) {
      json[r'room'] = this.room;
    } else {
      json[r'room'] = null;
    }
    json[r'sequence_id'] = this.sequenceId;
    json[r'utterances'] = this.utterances;
    return json;
  }

  /// Returns a new [IngestRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IngestRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "IngestRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "IngestRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return IngestRequest(
        audioChunksBase64: json[r'audio_chunks_base64'] is Iterable
            ? (json[r'audio_chunks_base64'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        deviceId: mapValueOfType<String>(json, r'device_id')!,
        meetingTitle: mapValueOfType<String>(json, r'meeting_title'),
        room: mapValueOfType<String>(json, r'room'),
        sequenceId: mapValueOfType<String>(json, r'sequence_id')!,
        utterances: IngestUtteranceDto.listFromJson(json[r'utterances']),
      );
    }
    return null;
  }

  static List<IngestRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IngestRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IngestRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IngestRequest> mapFromJson(dynamic json) {
    final map = <String, IngestRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IngestRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IngestRequest-objects as value to a dart map
  static Map<String, List<IngestRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IngestRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IngestRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'device_id',
    'sequence_id',
  };
}
