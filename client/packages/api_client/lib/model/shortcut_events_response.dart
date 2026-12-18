//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ShortcutEventsResponse {
  /// Returns a new [ShortcutEventsResponse] instance.
  ShortcutEventsResponse({
    required this.applied,
    required this.skipped,
  });

  /// Events applied to a transaction.
  ///
  /// Minimum value: 0
  int applied;

  /// Duplicate, unknown or invalid events.
  ///
  /// Minimum value: 0
  int skipped;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShortcutEventsResponse &&
          other.applied == applied &&
          other.skipped == skipped;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (applied.hashCode) + (skipped.hashCode);

  @override
  String toString() =>
      'ShortcutEventsResponse[applied=$applied, skipped=$skipped]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'applied'] = this.applied;
    json[r'skipped'] = this.skipped;
    return json;
  }

  /// Returns a new [ShortcutEventsResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ShortcutEventsResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ShortcutEventsResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ShortcutEventsResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ShortcutEventsResponse(
        applied: mapValueOfType<int>(json, r'applied')!,
        skipped: mapValueOfType<int>(json, r'skipped')!,
      );
    }
    return null;
  }

  static List<ShortcutEventsResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ShortcutEventsResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ShortcutEventsResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ShortcutEventsResponse> mapFromJson(dynamic json) {
    final map = <String, ShortcutEventsResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ShortcutEventsResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ShortcutEventsResponse-objects as value to a dart map
  static Map<String, List<ShortcutEventsResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ShortcutEventsResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ShortcutEventsResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'applied',
    'skipped',
  };
}
