//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HighlightDayResponse {
  /// Returns a new [HighlightDayResponse] instance.
  HighlightDayResponse({
    required this.date,
    this.highlight,
  });

  /// The resolved calendar day.
  DateTime date;

  /// The day's Highlight, when locked.
  HighlightDto? highlight;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HighlightDayResponse &&
          other.date == date &&
          other.highlight == highlight;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) + (highlight == null ? 0 : highlight!.hashCode);

  @override
  String toString() => 'HighlightDayResponse[date=$date, highlight=$highlight]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    if (this.highlight != null) {
      json[r'highlight'] = this.highlight;
    } else {
      json[r'highlight'] = null;
    }
    return json;
  }

  /// Returns a new [HighlightDayResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HighlightDayResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HighlightDayResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HighlightDayResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HighlightDayResponse(
        date: mapDateTime(json, r'date', r'')!,
        highlight: HighlightDto.fromJson(json[r'highlight']),
      );
    }
    return null;
  }

  static List<HighlightDayResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HighlightDayResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HighlightDayResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HighlightDayResponse> mapFromJson(dynamic json) {
    final map = <String, HighlightDayResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HighlightDayResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HighlightDayResponse-objects as value to a dart map
  static Map<String, List<HighlightDayResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HighlightDayResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HighlightDayResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
  };
}
