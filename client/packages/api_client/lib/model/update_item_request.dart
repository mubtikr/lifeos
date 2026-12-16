//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateItemRequest {
  /// Returns a new [UpdateItemRequest] instance.
  UpdateItemRequest({
    this.clearPrimaryCategory,
    this.primaryCategoryId,
    this.progressPct,
    this.title,
    this.topics = const [],
  });

  /// When true, clears `primary_category_id`.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? clearPrimaryCategory;

  /// New taxonomy category when set.
  String? primaryCategoryId;

  /// New completion percentage decimal string.
  String? progressPct;

  /// New title.
  String? title;

  /// New topic tags.
  List<String>? topics;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateItemRequest &&
          other.clearPrimaryCategory == clearPrimaryCategory &&
          other.primaryCategoryId == primaryCategoryId &&
          other.progressPct == progressPct &&
          other.title == title &&
          _deepEquality.equals(other.topics, topics);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clearPrimaryCategory == null ? 0 : clearPrimaryCategory!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (progressPct == null ? 0 : progressPct!.hashCode) +
      (title == null ? 0 : title!.hashCode) +
      (topics == null ? 0 : topics!.hashCode);

  @override
  String toString() =>
      'UpdateItemRequest[clearPrimaryCategory=$clearPrimaryCategory, primaryCategoryId=$primaryCategoryId, progressPct=$progressPct, title=$title, topics=$topics]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.clearPrimaryCategory != null) {
      json[r'clear_primary_category'] = this.clearPrimaryCategory;
    } else {
      json[r'clear_primary_category'] = null;
    }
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
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    if (this.topics != null) {
      json[r'topics'] = this.topics;
    } else {
      json[r'topics'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateItemRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateItemRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateItemRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateItemRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateItemRequest(
        clearPrimaryCategory:
            mapValueOfType<bool>(json, r'clear_primary_category'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        progressPct: mapValueOfType<String>(json, r'progress_pct'),
        title: mapValueOfType<String>(json, r'title'),
        topics: json[r'topics'] is Iterable
            ? (json[r'topics'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<UpdateItemRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateItemRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateItemRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateItemRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateItemRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateItemRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateItemRequest-objects as value to a dart map
  static Map<String, List<UpdateItemRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateItemRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateItemRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{};
}
