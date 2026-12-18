//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ItemDetailDto {
  /// Returns a new [ItemDetailDto] instance.
  ItemDetailDto({
    this.author,
    this.categoryName,
    required this.chunksCount,
    this.coverUrl,
    required this.createdAt,
    this.currentChapter,
    this.estimatedHours,
    required this.experimentsCount,
    this.goalRelevanceScore,
    required this.id,
    this.isbn,
    required this.itemType,
    this.primaryCategoryId,
    required this.progressPct,
    required this.title,
    this.topics = const [],
    this.totalPages,
    required this.updatedAt,
    this.url,
    this.chunks = const [],
  });

  /// Optional author / instructor.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? author;

  /// Resolved taxonomy category name when assigned.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? categoryName;

  /// Number of indexed chunks.
  int chunksCount;

  /// Optional cover image URL.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? coverUrl;

  /// RFC 3339 creation instant.
  String createdAt;

  /// Optional current chapter marker.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? currentChapter;

  /// Optional estimated study hours decimal string.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? estimatedHours;

  /// Number of converted experiments.
  int experimentsCount;

  /// Decimal string Goal Relevance Score (0.1–1.0).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? goalRelevanceScore;

  /// Primary key.
  String id;

  /// Optional ISBN.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? isbn;

  /// Resource kind.
  String itemType;

  /// Optional taxonomy category.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? primaryCategoryId;

  /// Decimal string percentage.
  String progressPct;

  /// Title.
  String title;

  /// Topic tags.
  List<String> topics;

  /// Optional page count.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? totalPages;

  /// RFC 3339 update instant.
  String updatedAt;

  /// Optional canonical resource URL.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? url;

  /// Chunks (chapter notes / highlights) in creation order.
  List<ChunkDto> chunks;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemDetailDto &&
          other.author == author &&
          other.categoryName == categoryName &&
          other.chunksCount == chunksCount &&
          other.coverUrl == coverUrl &&
          other.createdAt == createdAt &&
          other.currentChapter == currentChapter &&
          other.estimatedHours == estimatedHours &&
          other.experimentsCount == experimentsCount &&
          other.goalRelevanceScore == goalRelevanceScore &&
          other.id == id &&
          other.isbn == isbn &&
          other.itemType == itemType &&
          other.primaryCategoryId == primaryCategoryId &&
          other.progressPct == progressPct &&
          other.title == title &&
          _deepEquality.equals(other.topics, topics) &&
          other.totalPages == totalPages &&
          other.updatedAt == updatedAt &&
          other.url == url &&
          _deepEquality.equals(other.chunks, chunks);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (author == null ? 0 : author!.hashCode) +
      (categoryName == null ? 0 : categoryName!.hashCode) +
      (chunksCount.hashCode) +
      (coverUrl == null ? 0 : coverUrl!.hashCode) +
      (createdAt.hashCode) +
      (currentChapter == null ? 0 : currentChapter!.hashCode) +
      (estimatedHours == null ? 0 : estimatedHours!.hashCode) +
      (experimentsCount.hashCode) +
      (goalRelevanceScore == null ? 0 : goalRelevanceScore!.hashCode) +
      (id.hashCode) +
      (isbn == null ? 0 : isbn!.hashCode) +
      (itemType.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (progressPct.hashCode) +
      (title.hashCode) +
      (topics.hashCode) +
      (totalPages == null ? 0 : totalPages!.hashCode) +
      (updatedAt.hashCode) +
      (url == null ? 0 : url!.hashCode) +
      (chunks.hashCode);

  @override
  String toString() =>
      'ItemDetailDto[author=$author, categoryName=$categoryName, chunksCount=$chunksCount, coverUrl=$coverUrl, createdAt=$createdAt, currentChapter=$currentChapter, estimatedHours=$estimatedHours, experimentsCount=$experimentsCount, goalRelevanceScore=$goalRelevanceScore, id=$id, isbn=$isbn, itemType=$itemType, primaryCategoryId=$primaryCategoryId, progressPct=$progressPct, title=$title, topics=$topics, totalPages=$totalPages, updatedAt=$updatedAt, url=$url, chunks=$chunks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.author != null) {
      json[r'author'] = this.author;
    } else {
      json[r'author'] = null;
    }
    if (this.categoryName != null) {
      json[r'category_name'] = this.categoryName;
    } else {
      json[r'category_name'] = null;
    }
    json[r'chunks_count'] = this.chunksCount;
    if (this.coverUrl != null) {
      json[r'cover_url'] = this.coverUrl;
    } else {
      json[r'cover_url'] = null;
    }
    json[r'created_at'] = this.createdAt;
    if (this.currentChapter != null) {
      json[r'current_chapter'] = this.currentChapter;
    } else {
      json[r'current_chapter'] = null;
    }
    if (this.estimatedHours != null) {
      json[r'estimated_hours'] = this.estimatedHours;
    } else {
      json[r'estimated_hours'] = null;
    }
    json[r'experiments_count'] = this.experimentsCount;
    if (this.goalRelevanceScore != null) {
      json[r'goal_relevance_score'] = this.goalRelevanceScore;
    } else {
      json[r'goal_relevance_score'] = null;
    }
    json[r'id'] = this.id;
    if (this.isbn != null) {
      json[r'isbn'] = this.isbn;
    } else {
      json[r'isbn'] = null;
    }
    json[r'item_type'] = this.itemType;
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    json[r'progress_pct'] = this.progressPct;
    json[r'title'] = this.title;
    json[r'topics'] = this.topics;
    if (this.totalPages != null) {
      json[r'total_pages'] = this.totalPages;
    } else {
      json[r'total_pages'] = null;
    }
    json[r'updated_at'] = this.updatedAt;
    if (this.url != null) {
      json[r'url'] = this.url;
    } else {
      json[r'url'] = null;
    }
    json[r'chunks'] = this.chunks;
    return json;
  }

  /// Returns a new [ItemDetailDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ItemDetailDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ItemDetailDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ItemDetailDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ItemDetailDto(
        author: mapValueOfType<String>(json, r'author'),
        categoryName: mapValueOfType<String>(json, r'category_name'),
        chunksCount: mapValueOfType<int>(json, r'chunks_count')!,
        coverUrl: mapValueOfType<String>(json, r'cover_url'),
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        currentChapter: mapValueOfType<String>(json, r'current_chapter'),
        estimatedHours: mapValueOfType<String>(json, r'estimated_hours'),
        experimentsCount: mapValueOfType<int>(json, r'experiments_count')!,
        goalRelevanceScore:
            mapValueOfType<String>(json, r'goal_relevance_score'),
        id: mapValueOfType<String>(json, r'id')!,
        isbn: mapValueOfType<String>(json, r'isbn'),
        itemType: mapValueOfType<String>(json, r'item_type')!,
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        progressPct: mapValueOfType<String>(json, r'progress_pct')!,
        title: mapValueOfType<String>(json, r'title')!,
        topics: json[r'topics'] is Iterable
            ? (json[r'topics'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        totalPages: mapValueOfType<int>(json, r'total_pages'),
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
        url: mapValueOfType<String>(json, r'url'),
        chunks: ChunkDto.listFromJson(json[r'chunks']),
      );
    }
    return null;
  }

  static List<ItemDetailDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ItemDetailDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ItemDetailDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ItemDetailDto> mapFromJson(dynamic json) {
    final map = <String, ItemDetailDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ItemDetailDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ItemDetailDto-objects as value to a dart map
  static Map<String, List<ItemDetailDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ItemDetailDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ItemDetailDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'chunks_count',
    'created_at',
    'experiments_count',
    'id',
    'item_type',
    'progress_pct',
    'title',
    'topics',
    'updated_at',
    'chunks',
  };
}
