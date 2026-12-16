//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ItemDto {
  /// Returns a new [ItemDto] instance.
  ItemDto({
    required this.createdAt,
    this.goalRelevanceScore,
    required this.id,
    required this.itemType,
    this.primaryCategoryId,
    required this.progressPct,
    required this.title,
    this.topics = const [],
    required this.updatedAt,
  });

  /// RFC 3339 creation instant.
  String createdAt;

  /// Decimal string Goal Relevance Score (0.1–1.0).
  String? goalRelevanceScore;

  /// Primary key.
  String id;

  /// Resource kind.
  String itemType;

  /// Optional taxonomy category.
  String? primaryCategoryId;

  /// Decimal string percentage.
  String progressPct;

  /// Title.
  String title;

  /// Topic tags.
  List<String> topics;

  /// RFC 3339 update instant.
  String updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemDto &&
          other.createdAt == createdAt &&
          other.goalRelevanceScore == goalRelevanceScore &&
          other.id == id &&
          other.itemType == itemType &&
          other.primaryCategoryId == primaryCategoryId &&
          other.progressPct == progressPct &&
          other.title == title &&
          _deepEquality.equals(other.topics, topics) &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (goalRelevanceScore == null ? 0 : goalRelevanceScore!.hashCode) +
      (id.hashCode) +
      (itemType.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (progressPct.hashCode) +
      (title.hashCode) +
      (topics.hashCode) +
      (updatedAt.hashCode);

  @override
  String toString() =>
      'ItemDto[createdAt=$createdAt, goalRelevanceScore=$goalRelevanceScore, id=$id, itemType=$itemType, primaryCategoryId=$primaryCategoryId, progressPct=$progressPct, title=$title, topics=$topics, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt;
    if (this.goalRelevanceScore != null) {
      json[r'goal_relevance_score'] = this.goalRelevanceScore;
    } else {
      json[r'goal_relevance_score'] = null;
    }
    json[r'id'] = this.id;
    json[r'item_type'] = this.itemType;
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    json[r'progress_pct'] = this.progressPct;
    json[r'title'] = this.title;
    json[r'topics'] = this.topics;
    json[r'updated_at'] = this.updatedAt;
    return json;
  }

  /// Returns a new [ItemDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ItemDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ItemDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ItemDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ItemDto(
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        goalRelevanceScore:
            mapValueOfType<String>(json, r'goal_relevance_score'),
        id: mapValueOfType<String>(json, r'id')!,
        itemType: mapValueOfType<String>(json, r'item_type')!,
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        progressPct: mapValueOfType<String>(json, r'progress_pct')!,
        title: mapValueOfType<String>(json, r'title')!,
        topics: json[r'topics'] is Iterable
            ? (json[r'topics'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
      );
    }
    return null;
  }

  static List<ItemDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ItemDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ItemDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ItemDto> mapFromJson(dynamic json) {
    final map = <String, ItemDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ItemDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ItemDto-objects as value to a dart map
  static Map<String, List<ItemDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ItemDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ItemDto.listFromJson(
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
    'item_type',
    'progress_pct',
    'title',
    'topics',
    'updated_at',
  };
}
