//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateHabitRequest {
  /// Returns a new [CreateHabitRequest] instance.
  CreateHabitRequest({
    required this.anchorEvent,
    required this.pillarId,
    this.primaryCategoryId,
    required this.seedAction,
    required this.targetAction,
    required this.title,
  });

  /// BJ Fogg anchor event, e.g. \"Immediately after Fajr\".
  String anchorEvent;

  /// Owning life pillar UUID.
  String pillarId;

  /// Optional cross-module category tag.
  String? primaryCategoryId;

  /// Micro-action under 2 minutes (Seed phase).
  String seedAction;

  /// Full operational volume (Rooted / Maintenance).
  String targetAction;

  /// Habit name.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateHabitRequest &&
          other.anchorEvent == anchorEvent &&
          other.pillarId == pillarId &&
          other.primaryCategoryId == primaryCategoryId &&
          other.seedAction == seedAction &&
          other.targetAction == targetAction &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (anchorEvent.hashCode) +
      (pillarId.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (seedAction.hashCode) +
      (targetAction.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'CreateHabitRequest[anchorEvent=$anchorEvent, pillarId=$pillarId, primaryCategoryId=$primaryCategoryId, seedAction=$seedAction, targetAction=$targetAction, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'anchor_event'] = this.anchorEvent;
    json[r'pillar_id'] = this.pillarId;
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    json[r'seed_action'] = this.seedAction;
    json[r'target_action'] = this.targetAction;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [CreateHabitRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateHabitRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateHabitRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateHabitRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateHabitRequest(
        anchorEvent: mapValueOfType<String>(json, r'anchor_event')!,
        pillarId: mapValueOfType<String>(json, r'pillar_id')!,
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        seedAction: mapValueOfType<String>(json, r'seed_action')!,
        targetAction: mapValueOfType<String>(json, r'target_action')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<CreateHabitRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateHabitRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateHabitRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateHabitRequest> mapFromJson(dynamic json) {
    final map = <String, CreateHabitRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateHabitRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateHabitRequest-objects as value to a dart map
  static Map<String, List<CreateHabitRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateHabitRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateHabitRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'anchor_event',
    'pillar_id',
    'seed_action',
    'target_action',
    'title',
  };
}
