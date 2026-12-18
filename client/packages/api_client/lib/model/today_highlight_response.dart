//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TodayHighlightResponse {
  /// Returns a new [TodayHighlightResponse] instance.
  TodayHighlightResponse({
    this.highlight,
  });

  /// The day's Highlight, or `null` when none exists yet.
  HighlightDto? highlight;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TodayHighlightResponse && other.highlight == highlight;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (highlight == null ? 0 : highlight!.hashCode);

  @override
  String toString() => 'TodayHighlightResponse[highlight=$highlight]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.highlight != null) {
      json[r'highlight'] = this.highlight;
    } else {
      json[r'highlight'] = null;
    }
    return json;
  }

  /// Returns a new [TodayHighlightResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TodayHighlightResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TodayHighlightResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TodayHighlightResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TodayHighlightResponse(
        highlight: HighlightDto.fromJson(json[r'highlight']),
      );
    }
    return null;
  }

  static List<TodayHighlightResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TodayHighlightResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TodayHighlightResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TodayHighlightResponse> mapFromJson(dynamic json) {
    final map = <String, TodayHighlightResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TodayHighlightResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TodayHighlightResponse-objects as value to a dart map
  static Map<String, List<TodayHighlightResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TodayHighlightResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TodayHighlightResponse.listFromJson(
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
