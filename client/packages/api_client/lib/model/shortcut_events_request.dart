//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ShortcutEventsRequest {
  /// Returns a new [ShortcutEventsRequest] instance.
  ShortcutEventsRequest({
    this.events = const [],
  });

  /// Up to 100 events.
  List<ShortcutEventDto> events;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShortcutEventsRequest &&
          _deepEquality.equals(other.events, events);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (events.hashCode);

  @override
  String toString() => 'ShortcutEventsRequest[events=$events]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'events'] = this.events;
    return json;
  }

  /// Returns a new [ShortcutEventsRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ShortcutEventsRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ShortcutEventsRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ShortcutEventsRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ShortcutEventsRequest(
        events: ShortcutEventDto.listFromJson(json[r'events']),
      );
    }
    return null;
  }

  static List<ShortcutEventsRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ShortcutEventsRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ShortcutEventsRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ShortcutEventsRequest> mapFromJson(dynamic json) {
    final map = <String, ShortcutEventsRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ShortcutEventsRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ShortcutEventsRequest-objects as value to a dart map
  static Map<String, List<ShortcutEventsRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ShortcutEventsRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ShortcutEventsRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'events',
  };
}
