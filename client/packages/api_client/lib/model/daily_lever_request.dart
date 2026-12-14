//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DailyLeverRequest {
  /// Returns a new [DailyLeverRequest] instance.
  DailyLeverRequest({
    required this.id,
    required this.parentId,
    required this.title,
  });

  /// Client-generated id (idempotent completion sync).
  String id;

  /// The Boss Fight this lever supports.
  String parentId;

  /// The gradual micro-habit.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyLeverRequest &&
          other.id == id &&
          other.parentId == parentId &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (parentId.hashCode) + (title.hashCode);

  @override
  String toString() =>
      'DailyLeverRequest[id=$id, parentId=$parentId, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'parent_id'] = this.parentId;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [DailyLeverRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DailyLeverRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DailyLeverRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DailyLeverRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DailyLeverRequest(
        id: mapValueOfType<String>(json, r'id')!,
        parentId: mapValueOfType<String>(json, r'parent_id')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<DailyLeverRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DailyLeverRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DailyLeverRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DailyLeverRequest> mapFromJson(dynamic json) {
    final map = <String, DailyLeverRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DailyLeverRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DailyLeverRequest-objects as value to a dart map
  static Map<String, List<DailyLeverRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DailyLeverRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DailyLeverRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'parent_id',
    'title',
  };
}
