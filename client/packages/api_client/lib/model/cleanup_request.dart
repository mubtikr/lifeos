//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CleanupRequest {
  /// Returns a new [CleanupRequest] instance.
  CleanupRequest({
    this.cutoffIso,
  });

  /// Blocks ending before this RFC3339 instant are expired (defaults to now).
  String? cutoffIso;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CleanupRequest && other.cutoffIso == cutoffIso;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (cutoffIso == null ? 0 : cutoffIso!.hashCode);

  @override
  String toString() => 'CleanupRequest[cutoffIso=$cutoffIso]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.cutoffIso != null) {
      json[r'cutoff_iso'] = this.cutoffIso;
    } else {
      json[r'cutoff_iso'] = null;
    }
    return json;
  }

  /// Returns a new [CleanupRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CleanupRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CleanupRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CleanupRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CleanupRequest(
        cutoffIso: mapValueOfType<String>(json, r'cutoff_iso'),
      );
    }
    return null;
  }

  static List<CleanupRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CleanupRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CleanupRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CleanupRequest> mapFromJson(dynamic json) {
    final map = <String, CleanupRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CleanupRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CleanupRequest-objects as value to a dart map
  static Map<String, List<CleanupRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CleanupRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CleanupRequest.listFromJson(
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
