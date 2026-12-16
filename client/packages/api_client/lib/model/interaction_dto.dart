//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InteractionDto {
  /// Returns a new [InteractionDto] instance.
  InteractionDto({
    required this.createdAt,
    required this.id,
    required this.interactionType,
    required this.occurredAt,
    required this.relationshipId,
    this.summary,
  });

  /// Creation instant.
  DateTime createdAt;

  /// Primary key.
  String id;

  /// visit | call | message | gift.
  String interactionType;

  /// When it happened.
  DateTime occurredAt;

  /// Owning relationship.
  String relationshipId;

  /// Optional one-line context.
  String? summary;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InteractionDto &&
          other.createdAt == createdAt &&
          other.id == id &&
          other.interactionType == interactionType &&
          other.occurredAt == occurredAt &&
          other.relationshipId == relationshipId &&
          other.summary == summary;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (id.hashCode) +
      (interactionType.hashCode) +
      (occurredAt.hashCode) +
      (relationshipId.hashCode) +
      (summary == null ? 0 : summary!.hashCode);

  @override
  String toString() =>
      'InteractionDto[createdAt=$createdAt, id=$id, interactionType=$interactionType, occurredAt=$occurredAt, relationshipId=$relationshipId, summary=$summary]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'id'] = this.id;
    json[r'interaction_type'] = this.interactionType;
    json[r'occurred_at'] = this.occurredAt.toUtc().toIso8601String();
    json[r'relationship_id'] = this.relationshipId;
    if (this.summary != null) {
      json[r'summary'] = this.summary;
    } else {
      json[r'summary'] = null;
    }
    return json;
  }

  /// Returns a new [InteractionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InteractionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "InteractionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "InteractionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return InteractionDto(
        createdAt: mapDateTime(json, r'created_at', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        interactionType: mapValueOfType<String>(json, r'interaction_type')!,
        occurredAt: mapDateTime(json, r'occurred_at', r'')!,
        relationshipId: mapValueOfType<String>(json, r'relationship_id')!,
        summary: mapValueOfType<String>(json, r'summary'),
      );
    }
    return null;
  }

  static List<InteractionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InteractionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InteractionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InteractionDto> mapFromJson(dynamic json) {
    final map = <String, InteractionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InteractionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InteractionDto-objects as value to a dart map
  static Map<String, List<InteractionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InteractionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InteractionDto.listFromJson(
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
    'interaction_type',
    'occurred_at',
    'relationship_id',
  };
}
