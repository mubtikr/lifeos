//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FactDto {
  /// Returns a new [FactDto] instance.
  FactDto({
    required this.createdAt,
    required this.factText,
    required this.id,
    required this.importance,
    this.memoryRank,
    this.participants = const [],
    this.pillarKey,
    required this.pinnedInCore,
    this.rawMediaPurgedAt,
    this.sourceDeviceId,
    this.sourceDeviceName,
    this.sourceExcerpt,
    required this.sourceModality,
    this.sourceTitle,
    this.supersededBy,
    required this.updatedAt,
    required this.validFrom,
    this.validUntil,
  });

  /// RFC 3339 creation instant.
  String createdAt;

  /// Fact content.
  String factText;

  /// Primary key.
  String id;

  /// Importance decimal string.
  String importance;

  /// Weighted memory rank decimal string (list/search hits only).
  String? memoryRank;

  /// Provenance participants.
  List<String> participants;

  /// Optional pillar key.
  String? pillarKey;

  /// True when pinned inside the Tier-1 core persona block.
  bool pinnedInCore;

  /// RFC 3339 purge instant for raw media.
  String? rawMediaPurgedAt;

  /// Provenance device id.
  String? sourceDeviceId;

  /// Optional originating device name (provenance enrichment).
  String? sourceDeviceName;

  /// Optional sanitized source excerpt (provenance enrichment).
  String? sourceExcerpt;

  /// Provenance modality wire value.
  String sourceModality;

  /// Optional source title (provenance enrichment).
  String? sourceTitle;

  /// Successor fact id when superseded.
  String? supersededBy;

  /// RFC 3339 update instant.
  String updatedAt;

  /// RFC 3339 valid-time start.
  String validFrom;

  /// RFC 3339 valid-time end (`None` for current truth).
  String? validUntil;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FactDto &&
          other.createdAt == createdAt &&
          other.factText == factText &&
          other.id == id &&
          other.importance == importance &&
          other.memoryRank == memoryRank &&
          _deepEquality.equals(other.participants, participants) &&
          other.pillarKey == pillarKey &&
          other.pinnedInCore == pinnedInCore &&
          other.rawMediaPurgedAt == rawMediaPurgedAt &&
          other.sourceDeviceId == sourceDeviceId &&
          other.sourceDeviceName == sourceDeviceName &&
          other.sourceExcerpt == sourceExcerpt &&
          other.sourceModality == sourceModality &&
          other.sourceTitle == sourceTitle &&
          other.supersededBy == supersededBy &&
          other.updatedAt == updatedAt &&
          other.validFrom == validFrom &&
          other.validUntil == validUntil;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (factText.hashCode) +
      (id.hashCode) +
      (importance.hashCode) +
      (memoryRank == null ? 0 : memoryRank!.hashCode) +
      (participants.hashCode) +
      (pillarKey == null ? 0 : pillarKey!.hashCode) +
      (pinnedInCore.hashCode) +
      (rawMediaPurgedAt == null ? 0 : rawMediaPurgedAt!.hashCode) +
      (sourceDeviceId == null ? 0 : sourceDeviceId!.hashCode) +
      (sourceDeviceName == null ? 0 : sourceDeviceName!.hashCode) +
      (sourceExcerpt == null ? 0 : sourceExcerpt!.hashCode) +
      (sourceModality.hashCode) +
      (sourceTitle == null ? 0 : sourceTitle!.hashCode) +
      (supersededBy == null ? 0 : supersededBy!.hashCode) +
      (updatedAt.hashCode) +
      (validFrom.hashCode) +
      (validUntil == null ? 0 : validUntil!.hashCode);

  @override
  String toString() =>
      'FactDto[createdAt=$createdAt, factText=$factText, id=$id, importance=$importance, memoryRank=$memoryRank, participants=$participants, pillarKey=$pillarKey, pinnedInCore=$pinnedInCore, rawMediaPurgedAt=$rawMediaPurgedAt, sourceDeviceId=$sourceDeviceId, sourceDeviceName=$sourceDeviceName, sourceExcerpt=$sourceExcerpt, sourceModality=$sourceModality, sourceTitle=$sourceTitle, supersededBy=$supersededBy, updatedAt=$updatedAt, validFrom=$validFrom, validUntil=$validUntil]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt;
    json[r'fact_text'] = this.factText;
    json[r'id'] = this.id;
    json[r'importance'] = this.importance;
    if (this.memoryRank != null) {
      json[r'memory_rank'] = this.memoryRank;
    } else {
      json[r'memory_rank'] = null;
    }
    json[r'participants'] = this.participants;
    if (this.pillarKey != null) {
      json[r'pillar_key'] = this.pillarKey;
    } else {
      json[r'pillar_key'] = null;
    }
    json[r'pinned_in_core'] = this.pinnedInCore;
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
    if (this.sourceDeviceName != null) {
      json[r'source_device_name'] = this.sourceDeviceName;
    } else {
      json[r'source_device_name'] = null;
    }
    if (this.sourceExcerpt != null) {
      json[r'source_excerpt'] = this.sourceExcerpt;
    } else {
      json[r'source_excerpt'] = null;
    }
    json[r'source_modality'] = this.sourceModality;
    if (this.sourceTitle != null) {
      json[r'source_title'] = this.sourceTitle;
    } else {
      json[r'source_title'] = null;
    }
    if (this.supersededBy != null) {
      json[r'superseded_by'] = this.supersededBy;
    } else {
      json[r'superseded_by'] = null;
    }
    json[r'updated_at'] = this.updatedAt;
    json[r'valid_from'] = this.validFrom;
    if (this.validUntil != null) {
      json[r'valid_until'] = this.validUntil;
    } else {
      json[r'valid_until'] = null;
    }
    return json;
  }

  /// Returns a new [FactDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FactDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FactDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FactDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FactDto(
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        factText: mapValueOfType<String>(json, r'fact_text')!,
        id: mapValueOfType<String>(json, r'id')!,
        importance: mapValueOfType<String>(json, r'importance')!,
        memoryRank: mapValueOfType<String>(json, r'memory_rank'),
        participants: json[r'participants'] is Iterable
            ? (json[r'participants'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        pillarKey: mapValueOfType<String>(json, r'pillar_key'),
        pinnedInCore: mapValueOfType<bool>(json, r'pinned_in_core')!,
        rawMediaPurgedAt: mapValueOfType<String>(json, r'raw_media_purged_at'),
        sourceDeviceId: mapValueOfType<String>(json, r'source_device_id'),
        sourceDeviceName: mapValueOfType<String>(json, r'source_device_name'),
        sourceExcerpt: mapValueOfType<String>(json, r'source_excerpt'),
        sourceModality: mapValueOfType<String>(json, r'source_modality')!,
        sourceTitle: mapValueOfType<String>(json, r'source_title'),
        supersededBy: mapValueOfType<String>(json, r'superseded_by'),
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
        validFrom: mapValueOfType<String>(json, r'valid_from')!,
        validUntil: mapValueOfType<String>(json, r'valid_until'),
      );
    }
    return null;
  }

  static List<FactDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FactDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FactDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FactDto> mapFromJson(dynamic json) {
    final map = <String, FactDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FactDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FactDto-objects as value to a dart map
  static Map<String, List<FactDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FactDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FactDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'created_at',
    'fact_text',
    'id',
    'importance',
    'participants',
    'pinned_in_core',
    'source_modality',
    'updated_at',
    'valid_from',
  };
}
