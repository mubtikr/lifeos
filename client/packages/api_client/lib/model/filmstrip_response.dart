//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FilmstripResponse {
  /// Returns a new [FilmstripResponse] instance.
  FilmstripResponse({
    required this.from,
    required this.range,
    this.slots = const [],
    required this.to,
  });

  /// First slot day (`YYYY-MM-DD`).
  DateTime from;

  /// `week` or `month`.
  String range;

  /// The ordered slots, oldest first.
  List<FilmstripSlotDto> slots;

  /// Last slot day (`YYYY-MM-DD`).
  DateTime to;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FilmstripResponse &&
          other.from == from &&
          other.range == range &&
          _deepEquality.equals(other.slots, slots) &&
          other.to == to;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (from.hashCode) + (range.hashCode) + (slots.hashCode) + (to.hashCode);

  @override
  String toString() =>
      'FilmstripResponse[from=$from, range=$range, slots=$slots, to=$to]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'from'] = _dateFormatter.format(this.from.toUtc());
    json[r'range'] = this.range;
    json[r'slots'] = this.slots;
    json[r'to'] = _dateFormatter.format(this.to.toUtc());
    return json;
  }

  /// Returns a new [FilmstripResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FilmstripResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FilmstripResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FilmstripResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FilmstripResponse(
        from: mapDateTime(json, r'from', r'')!,
        range: mapValueOfType<String>(json, r'range')!,
        slots: FilmstripSlotDto.listFromJson(json[r'slots']),
        to: mapDateTime(json, r'to', r'')!,
      );
    }
    return null;
  }

  static List<FilmstripResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FilmstripResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FilmstripResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FilmstripResponse> mapFromJson(dynamic json) {
    final map = <String, FilmstripResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FilmstripResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FilmstripResponse-objects as value to a dart map
  static Map<String, List<FilmstripResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FilmstripResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FilmstripResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from',
    'range',
    'slots',
    'to',
  };
}
