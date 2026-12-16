//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ChunkDto {
  /// Returns a new [ChunkDto] instance.
  ChunkDto({
    required this.content,
    required this.createdAt,
    required this.id,
    required this.knowledgeItemId,
  });

  /// Chunk body.
  String content;

  /// RFC 3339 creation instant.
  String createdAt;

  /// Primary key.
  String id;

  /// Parent item.
  String knowledgeItemId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChunkDto &&
          other.content == content &&
          other.createdAt == createdAt &&
          other.id == id &&
          other.knowledgeItemId == knowledgeItemId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (content.hashCode) +
      (createdAt.hashCode) +
      (id.hashCode) +
      (knowledgeItemId.hashCode);

  @override
  String toString() =>
      'ChunkDto[content=$content, createdAt=$createdAt, id=$id, knowledgeItemId=$knowledgeItemId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'content'] = this.content;
    json[r'created_at'] = this.createdAt;
    json[r'id'] = this.id;
    json[r'knowledge_item_id'] = this.knowledgeItemId;
    return json;
  }

  /// Returns a new [ChunkDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ChunkDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ChunkDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ChunkDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ChunkDto(
        content: mapValueOfType<String>(json, r'content')!,
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        id: mapValueOfType<String>(json, r'id')!,
        knowledgeItemId: mapValueOfType<String>(json, r'knowledge_item_id')!,
      );
    }
    return null;
  }

  static List<ChunkDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ChunkDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChunkDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ChunkDto> mapFromJson(dynamic json) {
    final map = <String, ChunkDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ChunkDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ChunkDto-objects as value to a dart map
  static Map<String, List<ChunkDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ChunkDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ChunkDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'content',
    'created_at',
    'id',
    'knowledge_item_id',
  };
}
