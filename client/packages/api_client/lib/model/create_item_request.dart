//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateItemRequest {
  /// Returns a new [CreateItemRequest] instance.
  CreateItemRequest({
    this.author,
    this.coverUrl,
    this.estimatedHours,
    this.isbn,
    required this.itemType,
    this.primaryCategoryId,
    this.progressPct,
    required this.title,
    this.topics = const [],
    this.totalPages,
    this.url,
  });

  /// Optional author / instructor.
  String? author;

  /// Optional cover image URL.
  String? coverUrl;

  /// Optional estimated study hours decimal string.
  String? estimatedHours;

  /// Optional ISBN-10/ISBN-13 (hyphens allowed).
  String? isbn;

  /// `book`, `course`, `playlist`, `article` or `skill`.
  String itemType;

  /// Optional taxonomy category.
  String? primaryCategoryId;

  /// Completion percentage decimal string (default `0`).
  String? progressPct;

  /// Resource title.
  String title;

  /// Topic tags (normalized server-side).
  List<String> topics;

  /// Optional page count.
  int? totalPages;

  /// Optional canonical resource URL.
  String? url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateItemRequest &&
          other.author == author &&
          other.coverUrl == coverUrl &&
          other.estimatedHours == estimatedHours &&
          other.isbn == isbn &&
          other.itemType == itemType &&
          other.primaryCategoryId == primaryCategoryId &&
          other.progressPct == progressPct &&
          other.title == title &&
          _deepEquality.equals(other.topics, topics) &&
          other.totalPages == totalPages &&
          other.url == url;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (author == null ? 0 : author!.hashCode) +
      (coverUrl == null ? 0 : coverUrl!.hashCode) +
      (estimatedHours == null ? 0 : estimatedHours!.hashCode) +
      (isbn == null ? 0 : isbn!.hashCode) +
      (itemType.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (progressPct == null ? 0 : progressPct!.hashCode) +
      (title.hashCode) +
      (topics.hashCode) +
      (totalPages == null ? 0 : totalPages!.hashCode) +
      (url == null ? 0 : url!.hashCode);

  @override
  String toString() =>
      'CreateItemRequest[author=$author, coverUrl=$coverUrl, estimatedHours=$estimatedHours, isbn=$isbn, itemType=$itemType, primaryCategoryId=$primaryCategoryId, progressPct=$progressPct, title=$title, topics=$topics, totalPages=$totalPages, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.author != null) {
      json[r'author'] = this.author;
    } else {
      json[r'author'] = null;
    }
    if (this.coverUrl != null) {
      json[r'cover_url'] = this.coverUrl;
    } else {
      json[r'cover_url'] = null;
    }
    if (this.estimatedHours != null) {
      json[r'estimated_hours'] = this.estimatedHours;
    } else {
      json[r'estimated_hours'] = null;
    }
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
    if (this.progressPct != null) {
      json[r'progress_pct'] = this.progressPct;
    } else {
      json[r'progress_pct'] = null;
    }
    json[r'title'] = this.title;
    json[r'topics'] = this.topics;
    if (this.totalPages != null) {
      json[r'total_pages'] = this.totalPages;
    } else {
      json[r'total_pages'] = null;
    }
    if (this.url != null) {
      json[r'url'] = this.url;
    } else {
      json[r'url'] = null;
    }
    return json;
  }

  /// Returns a new [CreateItemRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateItemRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateItemRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateItemRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateItemRequest(
        author: mapValueOfType<String>(json, r'author'),
        coverUrl: mapValueOfType<String>(json, r'cover_url'),
        estimatedHours: mapValueOfType<String>(json, r'estimated_hours'),
        isbn: mapValueOfType<String>(json, r'isbn'),
        itemType: mapValueOfType<String>(json, r'item_type')!,
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        progressPct: mapValueOfType<String>(json, r'progress_pct'),
        title: mapValueOfType<String>(json, r'title')!,
        topics: json[r'topics'] is Iterable
            ? (json[r'topics'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        totalPages: mapValueOfType<int>(json, r'total_pages'),
        url: mapValueOfType<String>(json, r'url'),
      );
    }
    return null;
  }

  static List<CreateItemRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateItemRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateItemRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateItemRequest> mapFromJson(dynamic json) {
    final map = <String, CreateItemRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateItemRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateItemRequest-objects as value to a dart map
  static Map<String, List<CreateItemRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateItemRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateItemRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'item_type',
    'title',
  };
}
