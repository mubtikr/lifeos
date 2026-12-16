//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExperimentDto {
  /// Returns a new [ExperimentDto] instance.
  ExperimentDto({
    required this.createdAt,
    required this.experimentType,
    required this.id,
    required this.knowledgeItemId,
    this.linkedEntityId,
    required this.status,
    required this.updatedAt,
  });

  /// RFC 3339 creation instant.
  String createdAt;

  /// Conversion target.
  String experimentType;

  /// Primary key.
  String id;

  /// Source owned resource.
  String knowledgeItemId;

  /// Linked habit/task id when created.
  String? linkedEntityId;

  /// Row status.
  String status;

  /// RFC 3339 update instant.
  String updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExperimentDto &&
          other.createdAt == createdAt &&
          other.experimentType == experimentType &&
          other.id == id &&
          other.knowledgeItemId == knowledgeItemId &&
          other.linkedEntityId == linkedEntityId &&
          other.status == status &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (experimentType.hashCode) +
      (id.hashCode) +
      (knowledgeItemId.hashCode) +
      (linkedEntityId == null ? 0 : linkedEntityId!.hashCode) +
      (status.hashCode) +
      (updatedAt.hashCode);

  @override
  String toString() =>
      'ExperimentDto[createdAt=$createdAt, experimentType=$experimentType, id=$id, knowledgeItemId=$knowledgeItemId, linkedEntityId=$linkedEntityId, status=$status, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt;
    json[r'experiment_type'] = this.experimentType;
    json[r'id'] = this.id;
    json[r'knowledge_item_id'] = this.knowledgeItemId;
    if (this.linkedEntityId != null) {
      json[r'linked_entity_id'] = this.linkedEntityId;
    } else {
      json[r'linked_entity_id'] = null;
    }
    json[r'status'] = this.status;
    json[r'updated_at'] = this.updatedAt;
    return json;
  }

  /// Returns a new [ExperimentDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExperimentDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ExperimentDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ExperimentDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ExperimentDto(
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        experimentType: mapValueOfType<String>(json, r'experiment_type')!,
        id: mapValueOfType<String>(json, r'id')!,
        knowledgeItemId: mapValueOfType<String>(json, r'knowledge_item_id')!,
        linkedEntityId: mapValueOfType<String>(json, r'linked_entity_id'),
        status: mapValueOfType<String>(json, r'status')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
      );
    }
    return null;
  }

  static List<ExperimentDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ExperimentDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExperimentDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExperimentDto> mapFromJson(dynamic json) {
    final map = <String, ExperimentDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExperimentDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExperimentDto-objects as value to a dart map
  static Map<String, List<ExperimentDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ExperimentDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExperimentDto.listFromJson(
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
    'experiment_type',
    'id',
    'knowledge_item_id',
    'status',
    'updated_at',
  };
}
