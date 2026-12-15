//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FocusTimeRequest {
  /// Returns a new [FocusTimeRequest] instance.
  FocusTimeRequest({
    required this.durationSecs,
    this.startedAt,
  });

  /// Focus duration in seconds (1..=86400).
  int durationSecs;

  /// When the focus interval started (defaults to now).
  DateTime? startedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusTimeRequest &&
          other.durationSecs == durationSecs &&
          other.startedAt == startedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (durationSecs.hashCode) + (startedAt == null ? 0 : startedAt!.hashCode);

  @override
  String toString() =>
      'FocusTimeRequest[durationSecs=$durationSecs, startedAt=$startedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'duration_secs'] = this.durationSecs;
    if (this.startedAt != null) {
      json[r'started_at'] = this.startedAt!.toUtc().toIso8601String();
    } else {
      json[r'started_at'] = null;
    }
    return json;
  }

  /// Returns a new [FocusTimeRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FocusTimeRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FocusTimeRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FocusTimeRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FocusTimeRequest(
        durationSecs: mapValueOfType<int>(json, r'duration_secs')!,
        startedAt: mapDateTime(json, r'started_at', r''),
      );
    }
    return null;
  }

  static List<FocusTimeRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FocusTimeRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FocusTimeRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FocusTimeRequest> mapFromJson(dynamic json) {
    final map = <String, FocusTimeRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FocusTimeRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FocusTimeRequest-objects as value to a dart map
  static Map<String, List<FocusTimeRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FocusTimeRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FocusTimeRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'duration_secs',
  };
}
