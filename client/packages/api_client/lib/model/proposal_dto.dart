//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ProposalDto {
  /// Returns a new [ProposalDto] instance.
  ProposalDto({
    this.candidates = const [],
    this.cognitiveProfile,
    this.conflict,
    required this.createdAt,
    this.externalEventId,
    required this.id,
    this.lifeosEventId,
    required this.proposedEnd,
    required this.proposedStart,
    this.rationale,
    required this.sourceModule,
    this.sourceTitle,
    required this.status,
    required this.title,
  });

  /// Ranked candidate slots persisted with the proposal (A16).
  List<ScoredSlotDto> candidates;

  /// Cognitive profile used to score the slot.
  String? cognitiveProfile;

  Object? conflict;

  /// Creation instant (A16).
  DateTime createdAt;

  /// Provider event id after a calendar write.
  String? externalEventId;

  /// Proposal id (deterministic `lifeos_event_id` seed).
  String id;

  /// Canonical `lifeos:<uuid>` ownership tag once written.
  String? lifeosEventId;

  /// Proposed end instant (UTC).
  DateTime proposedEnd;

  /// Proposed start instant (UTC).
  DateTime proposedStart;

  /// Why this slot was chosen (card copy).
  String? rationale;

  /// Module that produced the proposal.
  String sourceModule;

  /// Original title before any `[LifeOS]` auto-block tag (A16).
  String? sourceTitle;

  /// Lifecycle status (`pending|approved|shifted|dismissed`).
  String status;

  /// Proposed event title (prefixed `[LifeOS]` for Level 2 auto-blocks).
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProposalDto &&
          _deepEquality.equals(other.candidates, candidates) &&
          other.cognitiveProfile == cognitiveProfile &&
          other.conflict == conflict &&
          other.createdAt == createdAt &&
          other.externalEventId == externalEventId &&
          other.id == id &&
          other.lifeosEventId == lifeosEventId &&
          other.proposedEnd == proposedEnd &&
          other.proposedStart == proposedStart &&
          other.rationale == rationale &&
          other.sourceModule == sourceModule &&
          other.sourceTitle == sourceTitle &&
          other.status == status &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (candidates.hashCode) +
      (cognitiveProfile == null ? 0 : cognitiveProfile!.hashCode) +
      (conflict == null ? 0 : conflict!.hashCode) +
      (createdAt.hashCode) +
      (externalEventId == null ? 0 : externalEventId!.hashCode) +
      (id.hashCode) +
      (lifeosEventId == null ? 0 : lifeosEventId!.hashCode) +
      (proposedEnd.hashCode) +
      (proposedStart.hashCode) +
      (rationale == null ? 0 : rationale!.hashCode) +
      (sourceModule.hashCode) +
      (sourceTitle == null ? 0 : sourceTitle!.hashCode) +
      (status.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'ProposalDto[candidates=$candidates, cognitiveProfile=$cognitiveProfile, conflict=$conflict, createdAt=$createdAt, externalEventId=$externalEventId, id=$id, lifeosEventId=$lifeosEventId, proposedEnd=$proposedEnd, proposedStart=$proposedStart, rationale=$rationale, sourceModule=$sourceModule, sourceTitle=$sourceTitle, status=$status, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'candidates'] = this.candidates;
    if (this.cognitiveProfile != null) {
      json[r'cognitive_profile'] = this.cognitiveProfile;
    } else {
      json[r'cognitive_profile'] = null;
    }
    if (this.conflict != null) {
      json[r'conflict'] = this.conflict;
    } else {
      json[r'conflict'] = null;
    }
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    if (this.externalEventId != null) {
      json[r'external_event_id'] = this.externalEventId;
    } else {
      json[r'external_event_id'] = null;
    }
    json[r'id'] = this.id;
    if (this.lifeosEventId != null) {
      json[r'lifeos_event_id'] = this.lifeosEventId;
    } else {
      json[r'lifeos_event_id'] = null;
    }
    json[r'proposed_end'] = this.proposedEnd.toUtc().toIso8601String();
    json[r'proposed_start'] = this.proposedStart.toUtc().toIso8601String();
    if (this.rationale != null) {
      json[r'rationale'] = this.rationale;
    } else {
      json[r'rationale'] = null;
    }
    json[r'source_module'] = this.sourceModule;
    if (this.sourceTitle != null) {
      json[r'source_title'] = this.sourceTitle;
    } else {
      json[r'source_title'] = null;
    }
    json[r'status'] = this.status;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [ProposalDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ProposalDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ProposalDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ProposalDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ProposalDto(
        candidates: ScoredSlotDto.listFromJson(json[r'candidates']),
        cognitiveProfile: mapValueOfType<String>(json, r'cognitive_profile'),
        conflict: mapValueOfType<Object>(json, r'conflict'),
        createdAt: mapDateTime(json, r'created_at', r'')!,
        externalEventId: mapValueOfType<String>(json, r'external_event_id'),
        id: mapValueOfType<String>(json, r'id')!,
        lifeosEventId: mapValueOfType<String>(json, r'lifeos_event_id'),
        proposedEnd: mapDateTime(json, r'proposed_end', r'')!,
        proposedStart: mapDateTime(json, r'proposed_start', r'')!,
        rationale: mapValueOfType<String>(json, r'rationale'),
        sourceModule: mapValueOfType<String>(json, r'source_module')!,
        sourceTitle: mapValueOfType<String>(json, r'source_title'),
        status: mapValueOfType<String>(json, r'status')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<ProposalDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ProposalDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProposalDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ProposalDto> mapFromJson(dynamic json) {
    final map = <String, ProposalDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ProposalDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ProposalDto-objects as value to a dart map
  static Map<String, List<ProposalDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ProposalDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ProposalDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'candidates',
    'created_at',
    'id',
    'proposed_end',
    'proposed_start',
    'source_module',
    'status',
    'title',
  };
}
