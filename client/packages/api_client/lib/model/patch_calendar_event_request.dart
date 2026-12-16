//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PatchCalendarEventRequest {
  /// Returns a new [PatchCalendarEventRequest] instance.
  PatchCalendarEventRequest({
    this.end,
    this.location,
    this.notes,
    this.start,
    this.title,
  });

  /// New end instant (RFC3339), when changing it.
  DateTime? end;

  /// New location, when changing it.
  String? location;

  /// New notes, when changing them.
  String? notes;

  /// New start instant (RFC3339), when changing it.
  DateTime? start;

  /// New title, when changing it.
  String? title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PatchCalendarEventRequest &&
          other.end == end &&
          other.location == location &&
          other.notes == notes &&
          other.start == start &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (end == null ? 0 : end!.hashCode) +
      (location == null ? 0 : location!.hashCode) +
      (notes == null ? 0 : notes!.hashCode) +
      (start == null ? 0 : start!.hashCode) +
      (title == null ? 0 : title!.hashCode);

  @override
  String toString() =>
      'PatchCalendarEventRequest[end=$end, location=$location, notes=$notes, start=$start, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.end != null) {
      json[r'end'] = this.end!.toUtc().toIso8601String();
    } else {
      json[r'end'] = null;
    }
    if (this.location != null) {
      json[r'location'] = this.location;
    } else {
      json[r'location'] = null;
    }
    if (this.notes != null) {
      json[r'notes'] = this.notes;
    } else {
      json[r'notes'] = null;
    }
    if (this.start != null) {
      json[r'start'] = this.start!.toUtc().toIso8601String();
    } else {
      json[r'start'] = null;
    }
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    return json;
  }

  /// Returns a new [PatchCalendarEventRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PatchCalendarEventRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PatchCalendarEventRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PatchCalendarEventRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PatchCalendarEventRequest(
        end: mapDateTime(json, r'end', r''),
        location: mapValueOfType<String>(json, r'location'),
        notes: mapValueOfType<String>(json, r'notes'),
        start: mapDateTime(json, r'start', r''),
        title: mapValueOfType<String>(json, r'title'),
      );
    }
    return null;
  }

  static List<PatchCalendarEventRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PatchCalendarEventRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PatchCalendarEventRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PatchCalendarEventRequest> mapFromJson(dynamic json) {
    final map = <String, PatchCalendarEventRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PatchCalendarEventRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PatchCalendarEventRequest-objects as value to a dart map
  static Map<String, List<PatchCalendarEventRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PatchCalendarEventRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PatchCalendarEventRequest.listFromJson(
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
