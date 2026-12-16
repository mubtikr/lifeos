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
    required this.itemType,
    this.primaryCategoryId,
    this.progressPct,
    required this.title,
    this.topics = const [],
  });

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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateItemRequest &&
          other.itemType == itemType &&
          other.primaryCategoryId == primaryCategoryId &&
          other.progressPct == progressPct &&
          other.title == title &&
          _deepEquality.equals(other.topics, topics);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (itemType.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (progressPct == null ? 0 : progressPct!.hashCode) +
      (title.hashCode) +
      (topics.hashCode);

  @override
  String toString() =>
      'CreateItemRequest[itemType=$itemType, primaryCategoryId=$primaryCategoryId, progressPct=$progressPct, title=$title, topics=$topics]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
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
        itemType: mapValueOfType<String>(json, r'item_type')!,
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        progressPct: mapValueOfType<String>(json, r'progress_pct'),
        title: mapValueOfType<String>(json, r'title')!,
        topics: json[r'topics'] is Iterable
            ? (json[r'topics'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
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
