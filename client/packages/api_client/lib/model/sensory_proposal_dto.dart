//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SensoryProposalDto {
  /// Returns a new [SensoryProposalDto] instance.
  SensoryProposalDto({
    this.approvedAt,
    this.calendarProposalId,
    this.commitmentId,
    required this.createdAt,
    this.externalTaskId,
    required this.id,
    required this.kind,
    required this.payload,
    this.personName,
    required this.status,
    required this.title,
  });

  /// Approval instant.
  DateTime? approvedAt;

  /// Level 1 calendar proposal id.
  String? calendarProposalId;

  /// Commitment id.
  String? commitmentId;

  /// Creation instant.
  DateTime createdAt;

  /// External task id after approval.
  String? externalTaskId;

  /// Proposal id.
  String id;

  /// `commitment_by_me|commitment_to_me`.
  String kind;

  /// Triage payload.
  Object payload;

  /// Person name.
  String? personName;

  /// `pending|approved|dismissed`.
  String status;

  /// Title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SensoryProposalDto &&
          other.approvedAt == approvedAt &&
          other.calendarProposalId == calendarProposalId &&
          other.commitmentId == commitmentId &&
          other.createdAt == createdAt &&
          other.externalTaskId == externalTaskId &&
          other.id == id &&
          other.kind == kind &&
          other.payload == payload &&
          other.personName == personName &&
          other.status == status &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (approvedAt == null ? 0 : approvedAt!.hashCode) +
      (calendarProposalId == null ? 0 : calendarProposalId!.hashCode) +
      (commitmentId == null ? 0 : commitmentId!.hashCode) +
      (createdAt.hashCode) +
      (externalTaskId == null ? 0 : externalTaskId!.hashCode) +
      (id.hashCode) +
      (kind.hashCode) +
      (payload.hashCode) +
      (personName == null ? 0 : personName!.hashCode) +
      (status.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'SensoryProposalDto[approvedAt=$approvedAt, calendarProposalId=$calendarProposalId, commitmentId=$commitmentId, createdAt=$createdAt, externalTaskId=$externalTaskId, id=$id, kind=$kind, payload=$payload, personName=$personName, status=$status, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.approvedAt != null) {
      json[r'approved_at'] = this.approvedAt!.toUtc().toIso8601String();
    } else {
      json[r'approved_at'] = null;
    }
    if (this.calendarProposalId != null) {
      json[r'calendar_proposal_id'] = this.calendarProposalId;
    } else {
      json[r'calendar_proposal_id'] = null;
    }
    if (this.commitmentId != null) {
      json[r'commitment_id'] = this.commitmentId;
    } else {
      json[r'commitment_id'] = null;
    }
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    if (this.externalTaskId != null) {
      json[r'external_task_id'] = this.externalTaskId;
    } else {
      json[r'external_task_id'] = null;
    }
    json[r'id'] = this.id;
    json[r'kind'] = this.kind;
    json[r'payload'] = this.payload;
    if (this.personName != null) {
      json[r'person_name'] = this.personName;
    } else {
      json[r'person_name'] = null;
    }
    json[r'status'] = this.status;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [SensoryProposalDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SensoryProposalDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SensoryProposalDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SensoryProposalDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SensoryProposalDto(
        approvedAt: mapDateTime(json, r'approved_at', r''),
        calendarProposalId:
            mapValueOfType<String>(json, r'calendar_proposal_id'),
        commitmentId: mapValueOfType<String>(json, r'commitment_id'),
        createdAt: mapDateTime(json, r'created_at', r'')!,
        externalTaskId: mapValueOfType<String>(json, r'external_task_id'),
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        payload: mapValueOfType<Object>(json, r'payload')!,
        personName: mapValueOfType<String>(json, r'person_name'),
        status: mapValueOfType<String>(json, r'status')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<SensoryProposalDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SensoryProposalDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SensoryProposalDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SensoryProposalDto> mapFromJson(dynamic json) {
    final map = <String, SensoryProposalDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SensoryProposalDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SensoryProposalDto-objects as value to a dart map
  static Map<String, List<SensoryProposalDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SensoryProposalDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SensoryProposalDto.listFromJson(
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
    'id',
    'kind',
    'payload',
    'status',
    'title',
  };
}
