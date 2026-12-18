//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IngestFactRequest {
  /// Returns a new [IngestFactRequest] instance.
  IngestFactRequest({
    required this.factText,
    this.importance,
    this.participants = const [],
    this.pillarKey,
    this.rawMediaPurgedAt,
    this.sourceDeviceId,
    this.sourceExcerpt,
    this.sourceModality,
    this.sourceTitle,
  });

  /// Fact content.
  String factText;

  /// Importance decimal string in `0..=1` (default `0.5`).
  String? importance;

  /// Participants of the captured moment.
  List<String> participants;

  /// Optional pillar key (`deen`, `health`, …).
  String? pillarKey;

  /// RFC 3339 instant when raw media was purged after distillation (zero-raw-audio retention provenance, Doc 04 §5.9).
  String? rawMediaPurgedAt;

  /// Originating device id.
  String? sourceDeviceId;

  /// Optional sanitized source excerpt for provenance enrichment.
  String? sourceExcerpt;

  /// Provenance modality wire value (`chat`, `room_mic`, `call_audio`, `smart_glasses`, `mcp_tool`, `telemetry`, `finance`; default `chat`).
  String? sourceModality;

  /// Optional human-readable source title for provenance enrichment.
  String? sourceTitle;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IngestFactRequest &&
          other.factText == factText &&
          other.importance == importance &&
          _deepEquality.equals(other.participants, participants) &&
          other.pillarKey == pillarKey &&
          other.rawMediaPurgedAt == rawMediaPurgedAt &&
          other.sourceDeviceId == sourceDeviceId &&
          other.sourceExcerpt == sourceExcerpt &&
          other.sourceModality == sourceModality &&
          other.sourceTitle == sourceTitle;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (factText.hashCode) +
      (importance == null ? 0 : importance!.hashCode) +
      (participants.hashCode) +
      (pillarKey == null ? 0 : pillarKey!.hashCode) +
      (rawMediaPurgedAt == null ? 0 : rawMediaPurgedAt!.hashCode) +
      (sourceDeviceId == null ? 0 : sourceDeviceId!.hashCode) +
      (sourceExcerpt == null ? 0 : sourceExcerpt!.hashCode) +
      (sourceModality == null ? 0 : sourceModality!.hashCode) +
      (sourceTitle == null ? 0 : sourceTitle!.hashCode);

  @override
  String toString() =>
      'IngestFactRequest[factText=$factText, importance=$importance, participants=$participants, pillarKey=$pillarKey, rawMediaPurgedAt=$rawMediaPurgedAt, sourceDeviceId=$sourceDeviceId, sourceExcerpt=$sourceExcerpt, sourceModality=$sourceModality, sourceTitle=$sourceTitle]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'fact_text'] = this.factText;
    if (this.importance != null) {
      json[r'importance'] = this.importance;
    } else {
      json[r'importance'] = null;
    }
    json[r'participants'] = this.participants;
    if (this.pillarKey != null) {
      json[r'pillar_key'] = this.pillarKey;
    } else {
      json[r'pillar_key'] = null;
    }
    if (this.rawMediaPurgedAt != null) {
      json[r'raw_media_purged_at'] = this.rawMediaPurgedAt;
    } else {
      json[r'raw_media_purged_at'] = null;
    }
    if (this.sourceDeviceId != null) {
      json[r'source_device_id'] = this.sourceDeviceId;
    } else {
      json[r'source_device_id'] = null;
    }
    if (this.sourceExcerpt != null) {
      json[r'source_excerpt'] = this.sourceExcerpt;
    } else {
      json[r'source_excerpt'] = null;
    }
    if (this.sourceModality != null) {
      json[r'source_modality'] = this.sourceModality;
    } else {
      json[r'source_modality'] = null;
    }
    if (this.sourceTitle != null) {
      json[r'source_title'] = this.sourceTitle;
    } else {
      json[r'source_title'] = null;
    }
    return json;
  }

  /// Returns a new [IngestFactRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IngestFactRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "IngestFactRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "IngestFactRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return IngestFactRequest(
        factText: mapValueOfType<String>(json, r'fact_text')!,
        importance: mapValueOfType<String>(json, r'importance'),
        participants: json[r'participants'] is Iterable
            ? (json[r'participants'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        pillarKey: mapValueOfType<String>(json, r'pillar_key'),
        rawMediaPurgedAt: mapValueOfType<String>(json, r'raw_media_purged_at'),
        sourceDeviceId: mapValueOfType<String>(json, r'source_device_id'),
        sourceExcerpt: mapValueOfType<String>(json, r'source_excerpt'),
        sourceModality: mapValueOfType<String>(json, r'source_modality'),
        sourceTitle: mapValueOfType<String>(json, r'source_title'),
      );
    }
    return null;
  }

  static List<IngestFactRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IngestFactRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IngestFactRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IngestFactRequest> mapFromJson(dynamic json) {
    final map = <String, IngestFactRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IngestFactRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IngestFactRequest-objects as value to a dart map
  static Map<String, List<IngestFactRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IngestFactRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IngestFactRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'fact_text',
  };
}
