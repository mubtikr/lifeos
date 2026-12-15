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
    required this.connectorId,
    this.dueAt,
    required this.externalId,
    required this.id,
    required this.pillarKey,
    required this.status,
    required this.title,
    required this.updatedAt,
    required this.workspaceTag,
  });

  /// Source connector registration id.
  String connectorId;

  /// Deadline boundary.
  DateTime? dueAt;

  /// Platform task id.
  String externalId;

  /// Row id.
  String id;

  /// Pillar key stamped at ingest.
  String pillarKey;

  /// Lifecycle status.
  String status;

  /// Task title.
  String title;

  /// Last update instant.
  DateTime updatedAt;

  /// Isolated workspace tag.
  String workspaceTag;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExternalTaskDto &&
          other.connectorId == connectorId &&
          other.dueAt == dueAt &&
          other.externalId == externalId &&
          other.id == id &&
          other.pillarKey == pillarKey &&
          other.status == status &&
          other.title == title &&
          other.updatedAt == updatedAt &&
          other.workspaceTag == workspaceTag;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (connectorId.hashCode) +
      (dueAt == null ? 0 : dueAt!.hashCode) +
      (externalId.hashCode) +
      (id.hashCode) +
      (pillarKey.hashCode) +
      (status.hashCode) +
      (title.hashCode) +
      (updatedAt.hashCode) +
      (workspaceTag.hashCode);

  @override
  String toString() =>
      'ExternalTaskDto[connectorId=$connectorId, dueAt=$dueAt, externalId=$externalId, id=$id, pillarKey=$pillarKey, status=$status, title=$title, updatedAt=$updatedAt, workspaceTag=$workspaceTag]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'connector_id'] = this.connectorId;
    if (this.dueAt != null) {
      json[r'due_at'] = this.dueAt!.toUtc().toIso8601String();
    } else {
      json[r'due_at'] = null;
    }
    json[r'external_id'] = this.externalId;
    json[r'id'] = this.id;
    json[r'pillar_key'] = this.pillarKey;
    json[r'status'] = this.status;
    json[r'title'] = this.title;
    json[r'updated_at'] = this.updatedAt.toUtc().toIso8601String();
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
        connectorId: mapValueOfType<String>(json, r'connector_id')!,
        dueAt: mapDateTime(json, r'due_at', r''),
        externalId: mapValueOfType<String>(json, r'external_id')!,
        id: mapValueOfType<String>(json, r'id')!,
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        status: mapValueOfType<String>(json, r'status')!,
        title: mapValueOfType<String>(json, r'title')!,
        updatedAt: mapDateTime(json, r'updated_at', r'')!,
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
    'title',
    'updated_at',
    'workspace_tag',
  };
}
