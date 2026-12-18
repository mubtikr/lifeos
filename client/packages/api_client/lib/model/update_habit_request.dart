//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateHabitRequest {
  /// Returns a new [UpdateHabitRequest] instance.
  UpdateHabitRequest({
    this.anchorEvent,
    this.archived,
    this.primaryCategoryId,
    this.seedAction,
    this.targetAction,
    this.title,
  });

  /// New BJ Fogg anchor event.
  String? anchorEvent;

  /// Archive (`true`) or restore (`false`).
  bool? archived;

  /// New category tag (null clears it when explicitly provided).
  String? primaryCategoryId;

  /// New micro-action.
  String? seedAction;

  /// New target action.
  String? targetAction;

  /// New habit name.
  String? title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateHabitRequest &&
          other.anchorEvent == anchorEvent &&
          other.archived == archived &&
          other.primaryCategoryId == primaryCategoryId &&
          other.seedAction == seedAction &&
          other.targetAction == targetAction &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (anchorEvent == null ? 0 : anchorEvent!.hashCode) +
      (archived == null ? 0 : archived!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (seedAction == null ? 0 : seedAction!.hashCode) +
      (targetAction == null ? 0 : targetAction!.hashCode) +
      (title == null ? 0 : title!.hashCode);

  @override
  String toString() =>
      'UpdateHabitRequest[anchorEvent=$anchorEvent, archived=$archived, primaryCategoryId=$primaryCategoryId, seedAction=$seedAction, targetAction=$targetAction, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.anchorEvent != null) {
      json[r'anchor_event'] = this.anchorEvent;
    } else {
      json[r'anchor_event'] = null;
    }
    if (this.archived != null) {
      json[r'archived'] = this.archived;
    } else {
      json[r'archived'] = null;
    }
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    if (this.seedAction != null) {
      json[r'seed_action'] = this.seedAction;
    } else {
      json[r'seed_action'] = null;
    }
    if (this.targetAction != null) {
      json[r'target_action'] = this.targetAction;
    } else {
      json[r'target_action'] = null;
    }
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateHabitRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateHabitRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateHabitRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateHabitRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateHabitRequest(
        anchorEvent: mapValueOfType<String>(json, r'anchor_event'),
        archived: mapValueOfType<bool>(json, r'archived'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        seedAction: mapValueOfType<String>(json, r'seed_action'),
        targetAction: mapValueOfType<String>(json, r'target_action'),
        title: mapValueOfType<String>(json, r'title'),
      );
    }
    return null;
  }

  static List<UpdateHabitRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateHabitRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateHabitRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateHabitRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateHabitRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateHabitRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateHabitRequest-objects as value to a dart map
  static Map<String, List<UpdateHabitRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateHabitRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateHabitRequest.listFromJson(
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
