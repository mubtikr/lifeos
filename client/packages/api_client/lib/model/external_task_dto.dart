//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExternalTaskDto {
  /// Returns a new [ExternalTaskDto] instance.
  ExternalTaskDto({
    this.assigneeName,
    this.completedAt,
    required this.connectorId,
    this.description,
    this.dueAt,
    required this.externalId,
    required this.id,
    this.listName,
    this.parentId,
    required this.pillarKey,
    this.priority,
    required this.status,
    required this.syncState,
    required this.title,
    required this.updatedAt,
    this.url,
    required this.workspaceTag,
  });

  /// Assignee display name.
  String? assigneeName;

  /// Completion instant reported by the platform.
  DateTime? completedAt;

  /// Source connector registration id.
  String connectorId;

  /// Task description/notes.
  String? description;

  /// Deadline boundary.
  DateTime? dueAt;

  /// Platform task id.
  String externalId;

  /// Row id.
  String id;

  /// Platform list name, when known.
  String? listName;

  /// Parent task id for subtasks.
  String? parentId;

  /// Pillar key stamped at ingest.
  String pillarKey;

  /// Priority wire label (`urgent|high|normal|low`), when known.
  String? priority;

  /// Lifecycle status.
  String status;

  /// Sync state of this task row (`synced|pending|error`).
  String syncState;

  /// Task title.
  String title;

  /// Last update instant.
  DateTime updatedAt;

  /// Deep link on the source platform.
  String? url;

  /// Isolated workspace tag.
  String workspaceTag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExternalTaskDto &&
          other.assigneeName == assigneeName &&
          other.completedAt == completedAt &&
          other.connectorId == connectorId &&
          other.description == description &&
          other.dueAt == dueAt &&
          other.externalId == externalId &&
          other.id == id &&
          other.listName == listName &&
          other.parentId == parentId &&
          other.pillarKey == pillarKey &&
          other.priority == priority &&
          other.status == status &&
          other.syncState == syncState &&
          other.title == title &&
          other.updatedAt == updatedAt &&
          other.url == url &&
          other.workspaceTag == workspaceTag;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (assigneeName == null ? 0 : assigneeName!.hashCode) +
      (completedAt == null ? 0 : completedAt!.hashCode) +
      (connectorId.hashCode) +
      (description == null ? 0 : description!.hashCode) +
      (dueAt == null ? 0 : dueAt!.hashCode) +
      (externalId.hashCode) +
      (id.hashCode) +
      (listName == null ? 0 : listName!.hashCode) +
      (parentId == null ? 0 : parentId!.hashCode) +
      (pillarKey.hashCode) +
      (priority == null ? 0 : priority!.hashCode) +
      (status.hashCode) +
      (syncState.hashCode) +
      (title.hashCode) +
      (updatedAt.hashCode) +
      (url == null ? 0 : url!.hashCode) +
      (workspaceTag.hashCode);

  @override
  String toString() =>
      'ExternalTaskDto[assigneeName=$assigneeName, completedAt=$completedAt, connectorId=$connectorId, description=$description, dueAt=$dueAt, externalId=$externalId, id=$id, listName=$listName, parentId=$parentId, pillarKey=$pillarKey, priority=$priority, status=$status, syncState=$syncState, title=$title, updatedAt=$updatedAt, url=$url, workspaceTag=$workspaceTag]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.assigneeName != null) {
      json[r'assignee_name'] = this.assigneeName;
    } else {
      json[r'assignee_name'] = null;
    }
    if (this.completedAt != null) {
      json[r'completed_at'] = this.completedAt!.toUtc().toIso8601String();
    } else {
      json[r'completed_at'] = null;
    }
    json[r'connector_id'] = this.connectorId;
    if (this.description != null) {
      json[r'description'] = this.description;
    } else {
      json[r'description'] = null;
    }
    if (this.dueAt != null) {
      json[r'due_at'] = this.dueAt!.toUtc().toIso8601String();
    } else {
      json[r'due_at'] = null;
    }
    json[r'external_id'] = this.externalId;
    json[r'id'] = this.id;
    if (this.listName != null) {
      json[r'list_name'] = this.listName;
    } else {
      json[r'list_name'] = null;
    }
    if (this.parentId != null) {
      json[r'parent_id'] = this.parentId;
    } else {
      json[r'parent_id'] = null;
    }
    json[r'pillar_key'] = this.pillarKey;
    if (this.priority != null) {
      json[r'priority'] = this.priority;
    } else {
      json[r'priority'] = null;
    }
    json[r'status'] = this.status;
    json[r'sync_state'] = this.syncState;
    json[r'title'] = this.title;
    json[r'updated_at'] = this.updatedAt.toUtc().toIso8601String();
    if (this.url != null) {
      json[r'url'] = this.url;
    } else {
      json[r'url'] = null;
    }
    json[r'workspace_tag'] = this.workspaceTag;
    return json;
  }

  /// Returns a new [ExternalTaskDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExternalTaskDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ExternalTaskDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ExternalTaskDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ExternalTaskDto(
        assigneeName: mapValueOfType<String>(json, r'assignee_name'),
        completedAt: mapDateTime(json, r'completed_at', r''),
        connectorId: mapValueOfType<String>(json, r'connector_id')!,
        description: mapValueOfType<String>(json, r'description'),
        dueAt: mapDateTime(json, r'due_at', r''),
        externalId: mapValueOfType<String>(json, r'external_id')!,
        id: mapValueOfType<String>(json, r'id')!,
        listName: mapValueOfType<String>(json, r'list_name'),
        parentId: mapValueOfType<String>(json, r'parent_id'),
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        priority: mapValueOfType<String>(json, r'priority'),
        status: mapValueOfType<String>(json, r'status')!,
        syncState: mapValueOfType<String>(json, r'sync_state')!,
        title: mapValueOfType<String>(json, r'title')!,
        updatedAt: mapDateTime(json, r'updated_at', r'')!,
        url: mapValueOfType<String>(json, r'url'),
        workspaceTag: mapValueOfType<String>(json, r'workspace_tag')!,
      );
    }
    return null;
  }

  static List<ExternalTaskDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ExternalTaskDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExternalTaskDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExternalTaskDto> mapFromJson(dynamic json) {
    final map = <String, ExternalTaskDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExternalTaskDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExternalTaskDto-objects as value to a dart map
  static Map<String, List<ExternalTaskDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ExternalTaskDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExternalTaskDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'connector_id',
    'external_id',
    'id',
    'pillar_key',
    'status',
    'sync_state',
    'title',
    'updated_at',
    'workspace_tag',
  };
}
