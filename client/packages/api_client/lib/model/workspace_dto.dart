//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WorkspaceDto {
  /// Returns a new [WorkspaceDto] instance.
  WorkspaceDto({
    required this.connectorId,
    this.displayName,
    this.lastError,
    this.lastSyncedAt,
    required this.pillarKey,
    required this.syncState,
    required this.taskCount,
    this.teamName,
    required this.workspaceTag,
  });

  /// Registration id.
  String connectorId;

  /// Human-readable workspace display name.
  String? displayName;

  /// Last sync error message, when the last run failed.
  String? lastError;

  /// Last successful sync instant.
  DateTime? lastSyncedAt;

  /// Pillar key stamped on its tasks.
  String pillarKey;

  /// Sync state: `idle|syncing|ok|error`.
  String syncState;

  /// Number of synced tasks in this workspace.
  ///
  /// Minimum value: 0
  int taskCount;

  /// ClickUp team name, when known.
  String? teamName;

  /// Isolated workspace tag.
  String workspaceTag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WorkspaceDto &&
          other.connectorId == connectorId &&
          other.displayName == displayName &&
          other.lastError == lastError &&
          other.lastSyncedAt == lastSyncedAt &&
          other.pillarKey == pillarKey &&
          other.syncState == syncState &&
          other.taskCount == taskCount &&
          other.teamName == teamName &&
          other.workspaceTag == workspaceTag;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (connectorId.hashCode) +
      (displayName == null ? 0 : displayName!.hashCode) +
      (lastError == null ? 0 : lastError!.hashCode) +
      (lastSyncedAt == null ? 0 : lastSyncedAt!.hashCode) +
      (pillarKey.hashCode) +
      (syncState.hashCode) +
      (taskCount.hashCode) +
      (teamName == null ? 0 : teamName!.hashCode) +
      (workspaceTag.hashCode);

  @override
  String toString() =>
      'WorkspaceDto[connectorId=$connectorId, displayName=$displayName, lastError=$lastError, lastSyncedAt=$lastSyncedAt, pillarKey=$pillarKey, syncState=$syncState, taskCount=$taskCount, teamName=$teamName, workspaceTag=$workspaceTag]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'connector_id'] = this.connectorId;
    if (this.displayName != null) {
      json[r'display_name'] = this.displayName;
    } else {
      json[r'display_name'] = null;
    }
    if (this.lastError != null) {
      json[r'last_error'] = this.lastError;
    } else {
      json[r'last_error'] = null;
    }
    if (this.lastSyncedAt != null) {
      json[r'last_synced_at'] = this.lastSyncedAt!.toUtc().toIso8601String();
    } else {
      json[r'last_synced_at'] = null;
    }
    json[r'pillar_key'] = this.pillarKey;
    json[r'sync_state'] = this.syncState;
    json[r'task_count'] = this.taskCount;
    if (this.teamName != null) {
      json[r'team_name'] = this.teamName;
    } else {
      json[r'team_name'] = null;
    }
    json[r'workspace_tag'] = this.workspaceTag;
    return json;
  }

  /// Returns a new [WorkspaceDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WorkspaceDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "WorkspaceDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "WorkspaceDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return WorkspaceDto(
        connectorId: mapValueOfType<String>(json, r'connector_id')!,
        displayName: mapValueOfType<String>(json, r'display_name'),
        lastError: mapValueOfType<String>(json, r'last_error'),
        lastSyncedAt: mapDateTime(json, r'last_synced_at', r''),
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        syncState: mapValueOfType<String>(json, r'sync_state')!,
        taskCount: mapValueOfType<int>(json, r'task_count')!,
        teamName: mapValueOfType<String>(json, r'team_name'),
        workspaceTag: mapValueOfType<String>(json, r'workspace_tag')!,
      );
    }
    return null;
  }

  static List<WorkspaceDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <WorkspaceDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WorkspaceDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WorkspaceDto> mapFromJson(dynamic json) {
    final map = <String, WorkspaceDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WorkspaceDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WorkspaceDto-objects as value to a dart map
  static Map<String, List<WorkspaceDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<WorkspaceDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WorkspaceDto.listFromJson(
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
    'pillar_key',
    'sync_state',
    'task_count',
    'workspace_tag',
  };
}
