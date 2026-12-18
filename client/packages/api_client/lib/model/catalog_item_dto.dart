//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CatalogItemDto {
  /// Returns a new [CatalogItemDto] instance.
  CatalogItemDto({
    required this.courseTitle,
    required this.createdAt,
    this.durationMin,
    this.goalRelevanceScore,
    required this.id,
    required this.indexedAt,
    required this.isStale,
    this.providerUrl,
    required this.subscriptionId,
    this.topics = const [],
    this.url,
  });

  /// Included course title.
  String courseTitle;

  /// RFC 3339 creation instant.
  String createdAt;

  /// Optional course duration in minutes.
  int? durationMin;

  /// Decimal string Goal Relevance Score of the course (when scored).
  String? goalRelevanceScore;

  /// Primary key.
  String id;

  /// When this catalog row was last indexed.
  String indexedAt;

  /// Whether the catalog row is stale (older than 7 days).
  bool isStale;

  /// Provider website resolved from the owning subscription.
  String? providerUrl;

  /// Owning subscription.
  String subscriptionId;

  /// Topic tags.
  List<String> topics;

  /// Course URL.
  String? url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogItemDto &&
          other.courseTitle == courseTitle &&
          other.createdAt == createdAt &&
          other.durationMin == durationMin &&
          other.goalRelevanceScore == goalRelevanceScore &&
          other.id == id &&
          other.indexedAt == indexedAt &&
          other.isStale == isStale &&
          other.providerUrl == providerUrl &&
          other.subscriptionId == subscriptionId &&
          _deepEquality.equals(other.topics, topics) &&
          other.url == url;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (courseTitle.hashCode) +
      (createdAt.hashCode) +
      (durationMin == null ? 0 : durationMin!.hashCode) +
      (goalRelevanceScore == null ? 0 : goalRelevanceScore!.hashCode) +
      (id.hashCode) +
      (indexedAt.hashCode) +
      (isStale.hashCode) +
      (providerUrl == null ? 0 : providerUrl!.hashCode) +
      (subscriptionId.hashCode) +
      (topics.hashCode) +
      (url == null ? 0 : url!.hashCode);

  @override
  String toString() =>
      'CatalogItemDto[courseTitle=$courseTitle, createdAt=$createdAt, durationMin=$durationMin, goalRelevanceScore=$goalRelevanceScore, id=$id, indexedAt=$indexedAt, isStale=$isStale, providerUrl=$providerUrl, subscriptionId=$subscriptionId, topics=$topics, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'course_title'] = this.courseTitle;
    json[r'created_at'] = this.createdAt;
    if (this.durationMin != null) {
      json[r'duration_min'] = this.durationMin;
    } else {
      json[r'duration_min'] = null;
    }
    if (this.goalRelevanceScore != null) {
      json[r'goal_relevance_score'] = this.goalRelevanceScore;
    } else {
      json[r'goal_relevance_score'] = null;
    }
    json[r'id'] = this.id;
    json[r'indexed_at'] = this.indexedAt;
    json[r'is_stale'] = this.isStale;
    if (this.providerUrl != null) {
      json[r'provider_url'] = this.providerUrl;
    } else {
      json[r'provider_url'] = null;
    }
    json[r'subscription_id'] = this.subscriptionId;
    json[r'topics'] = this.topics;
    if (this.url != null) {
      json[r'url'] = this.url;
    } else {
      json[r'url'] = null;
    }
    return json;
  }

  /// Returns a new [CatalogItemDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CatalogItemDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CatalogItemDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CatalogItemDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CatalogItemDto(
        courseTitle: mapValueOfType<String>(json, r'course_title')!,
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        durationMin: mapValueOfType<int>(json, r'duration_min'),
        goalRelevanceScore:
            mapValueOfType<String>(json, r'goal_relevance_score'),
        id: mapValueOfType<String>(json, r'id')!,
        indexedAt: mapValueOfType<String>(json, r'indexed_at')!,
        isStale: mapValueOfType<bool>(json, r'is_stale')!,
        providerUrl: mapValueOfType<String>(json, r'provider_url'),
        subscriptionId: mapValueOfType<String>(json, r'subscription_id')!,
        topics: json[r'topics'] is Iterable
            ? (json[r'topics'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        url: mapValueOfType<String>(json, r'url'),
      );
    }
    return null;
  }

  static List<CatalogItemDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CatalogItemDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CatalogItemDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CatalogItemDto> mapFromJson(dynamic json) {
    final map = <String, CatalogItemDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CatalogItemDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CatalogItemDto-objects as value to a dart map
  static Map<String, List<CatalogItemDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CatalogItemDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CatalogItemDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'course_title',
    'created_at',
    'id',
    'indexed_at',
    'is_stale',
    'subscription_id',
    'topics',
  };
}
