//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BossFightRequest {
  /// Returns a new [BossFightRequest] instance.
  BossFightRequest({
    required this.id,
    required this.pillarKey,
    required this.title,
  });

  /// Client-generated id (idempotent completion sync).
  String id;

  /// The pillar the outcome serves.
  String pillarKey;

  /// The measurable 30-day outcome.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BossFightRequest &&
          other.id == id &&
          other.pillarKey == pillarKey &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (pillarKey.hashCode) + (title.hashCode);

  @override
  String toString() =>
      'BossFightRequest[id=$id, pillarKey=$pillarKey, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'pillar_key'] = this.pillarKey;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [BossFightRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BossFightRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BossFightRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BossFightRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BossFightRequest(
        id: mapValueOfType<String>(json, r'id')!,
        pillarKey: mapValueOfType<String>(json, r'pillar_key')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<BossFightRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BossFightRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BossFightRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BossFightRequest> mapFromJson(dynamic json) {
    final map = <String, BossFightRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BossFightRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BossFightRequest-objects as value to a dart map
  static Map<String, List<BossFightRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BossFightRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BossFightRequest.listFromJson(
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
    'pillar_key',
    'title',
  };
}
