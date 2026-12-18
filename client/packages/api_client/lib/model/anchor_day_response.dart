//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AnchorDayResponse {
  /// Returns a new [AnchorDayResponse] instance.
  AnchorDayResponse({
    this.anchor,
    required this.date,
  });

  /// That day's Memory Anchor, when saved.
  MemoryAnchorDto? anchor;

  /// The resolved calendar day.
  DateTime date;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AnchorDayResponse &&
          other.anchor == anchor &&
          other.date == date;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (anchor == null ? 0 : anchor!.hashCode) + (date.hashCode);

  @override
  String toString() => 'AnchorDayResponse[anchor=$anchor, date=$date]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.anchor != null) {
      json[r'anchor'] = this.anchor;
    } else {
      json[r'anchor'] = null;
    }
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    return json;
  }

  /// Returns a new [AnchorDayResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AnchorDayResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AnchorDayResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AnchorDayResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AnchorDayResponse(
        anchor: MemoryAnchorDto.fromJson(json[r'anchor']),
        date: mapDateTime(json, r'date', r'')!,
      );
    }
    return null;
  }

  static List<AnchorDayResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AnchorDayResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AnchorDayResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AnchorDayResponse> mapFromJson(dynamic json) {
    final map = <String, AnchorDayResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AnchorDayResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AnchorDayResponse-objects as value to a dart map
  static Map<String, List<AnchorDayResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AnchorDayResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AnchorDayResponse.listFromJson(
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
