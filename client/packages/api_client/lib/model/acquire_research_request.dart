//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AcquireResearchRequest {
  /// Returns a new [AcquireResearchRequest] instance.
  AcquireResearchRequest({
    required this.queryTopic,
  });

  /// What the user wants to learn or acquire.
  String queryTopic;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcquireResearchRequest && other.queryTopic == queryTopic;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (queryTopic.hashCode);

  @override
  String toString() => 'AcquireResearchRequest[queryTopic=$queryTopic]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'query_topic'] = this.queryTopic;
    return json;
  }

  /// Returns a new [AcquireResearchRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AcquireResearchRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AcquireResearchRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AcquireResearchRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AcquireResearchRequest(
        queryTopic: mapValueOfType<String>(json, r'query_topic')!,
      );
    }
    return null;
  }

  static List<AcquireResearchRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AcquireResearchRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AcquireResearchRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AcquireResearchRequest> mapFromJson(dynamic json) {
    final map = <String, AcquireResearchRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AcquireResearchRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AcquireResearchRequest-objects as value to a dart map
  static Map<String, List<AcquireResearchRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AcquireResearchRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AcquireResearchRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'query_topic',
  };
}
