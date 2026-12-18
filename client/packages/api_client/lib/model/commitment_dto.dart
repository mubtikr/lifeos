//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CommitmentDto {
  /// Returns a new [CommitmentDto] instance.
  CommitmentDto({
    required this.createdAt,
    required this.description,
    required this.direction,
    this.dueDate,
    required this.id,
    this.linkedTaskId,
    this.personName,
    this.relationshipId,
    required this.status,
  });

  /// Creation instant.
  DateTime createdAt;

  /// Promise description.
  String description;

  /// `owed_by_me|waiting_for`.
  String direction;

  /// Due date.
  DateTime? dueDate;

  /// Commitment id.
  String id;

  /// Linked task id after approval.
  String? linkedTaskId;

  /// Person name.
  String? personName;

  /// Related person id.
  String? relationshipId;

  /// Lifecycle status.
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CommitmentDto &&
          other.createdAt == createdAt &&
          other.description == description &&
          other.direction == direction &&
          other.dueDate == dueDate &&
          other.id == id &&
          other.linkedTaskId == linkedTaskId &&
          other.personName == personName &&
          other.relationshipId == relationshipId &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (description.hashCode) +
      (direction.hashCode) +
      (dueDate == null ? 0 : dueDate!.hashCode) +
      (id.hashCode) +
      (linkedTaskId == null ? 0 : linkedTaskId!.hashCode) +
      (personName == null ? 0 : personName!.hashCode) +
      (relationshipId == null ? 0 : relationshipId!.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'CommitmentDto[createdAt=$createdAt, description=$description, direction=$direction, dueDate=$dueDate, id=$id, linkedTaskId=$linkedTaskId, personName=$personName, relationshipId=$relationshipId, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'description'] = this.description;
    json[r'direction'] = this.direction;
    if (this.dueDate != null) {
      json[r'due_date'] = _dateFormatter.format(this.dueDate!.toUtc());
    } else {
      json[r'due_date'] = null;
    }
    json[r'id'] = this.id;
    if (this.linkedTaskId != null) {
      json[r'linked_task_id'] = this.linkedTaskId;
    } else {
      json[r'linked_task_id'] = null;
    }
    if (this.personName != null) {
      json[r'person_name'] = this.personName;
    } else {
      json[r'person_name'] = null;
    }
    if (this.relationshipId != null) {
      json[r'relationship_id'] = this.relationshipId;
    } else {
      json[r'relationship_id'] = null;
    }
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [CommitmentDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CommitmentDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CommitmentDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CommitmentDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CommitmentDto(
        createdAt: mapDateTime(json, r'created_at', r'')!,
        description: mapValueOfType<String>(json, r'description')!,
        direction: mapValueOfType<String>(json, r'direction')!,
        dueDate: mapDateTime(json, r'due_date', r''),
        id: mapValueOfType<String>(json, r'id')!,
        linkedTaskId: mapValueOfType<String>(json, r'linked_task_id'),
        personName: mapValueOfType<String>(json, r'person_name'),
        relationshipId: mapValueOfType<String>(json, r'relationship_id'),
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<CommitmentDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CommitmentDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CommitmentDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CommitmentDto> mapFromJson(dynamic json) {
    final map = <String, CommitmentDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CommitmentDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CommitmentDto-objects as value to a dart map
  static Map<String, List<CommitmentDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CommitmentDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CommitmentDto.listFromJson(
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
    'description',
    'direction',
    'id',
    'status',
  };
}
