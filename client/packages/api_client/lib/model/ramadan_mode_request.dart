//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RamadanModeRequest {
  /// Returns a new [RamadanModeRequest] instance.
  RamadanModeRequest({
    this.apply,
    required this.date,
  });

  /// When true the active regimens' anchors are rewritten to the template.
  bool? apply;

  /// ISO date `YYYY-MM-DD` to evaluate/adapt for.
  String date;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RamadanModeRequest && other.apply == apply && other.date == date;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (apply == null ? 0 : apply!.hashCode) + (date.hashCode);

  @override
  String toString() => 'RamadanModeRequest[apply=$apply, date=$date]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.apply != null) {
      json[r'apply'] = this.apply;
    } else {
      json[r'apply'] = null;
    }
    json[r'date'] = this.date;
    return json;
  }

  /// Returns a new [RamadanModeRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RamadanModeRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RamadanModeRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RamadanModeRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RamadanModeRequest(
        apply: mapValueOfType<bool>(json, r'apply'),
        date: mapValueOfType<String>(json, r'date')!,
      );
    }
    return null;
  }

  static List<RamadanModeRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RamadanModeRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RamadanModeRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RamadanModeRequest> mapFromJson(dynamic json) {
    final map = <String, RamadanModeRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RamadanModeRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RamadanModeRequest-objects as value to a dart map
  static Map<String, List<RamadanModeRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RamadanModeRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RamadanModeRequest.listFromJson(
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
