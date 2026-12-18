//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdatePreferencesRequest {
  /// Returns a new [UpdatePreferencesRequest] instance.
  UpdatePreferencesRequest({
    required this.policy,
  });

  /// Replacement sanctuary policy.
  SanctuaryPolicyDto policy;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdatePreferencesRequest && other.policy == policy;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (policy.hashCode);

  @override
  String toString() => 'UpdatePreferencesRequest[policy=$policy]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'policy'] = this.policy;
    return json;
  }

  /// Returns a new [UpdatePreferencesRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdatePreferencesRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdatePreferencesRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdatePreferencesRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdatePreferencesRequest(
        policy: SanctuaryPolicyDto.fromJson(json[r'policy'])!,
      );
    }
    return null;
  }

  static List<UpdatePreferencesRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdatePreferencesRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdatePreferencesRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdatePreferencesRequest> mapFromJson(dynamic json) {
    final map = <String, UpdatePreferencesRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdatePreferencesRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdatePreferencesRequest-objects as value to a dart map
  static Map<String, List<UpdatePreferencesRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdatePreferencesRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdatePreferencesRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'policy',
  };
}
