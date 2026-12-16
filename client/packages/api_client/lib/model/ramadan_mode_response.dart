//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RamadanModeResponse {
  /// Returns a new [RamadanModeResponse] instance.
  RamadanModeResponse({
    this.adaptations = const [],
    required this.disclaimer,
    required this.isRamadan,
  });

  /// Per-regimen adaptations.
  List<RamadanAdaptationDto> adaptations;

  /// Mandatory disclaimer.
  String disclaimer;

  /// True when the date falls in Ramadan.
  bool isRamadan;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RamadanModeResponse &&
          _deepEquality.equals(other.adaptations, adaptations) &&
          other.disclaimer == disclaimer &&
          other.isRamadan == isRamadan;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (adaptations.hashCode) + (disclaimer.hashCode) + (isRamadan.hashCode);

  @override
  String toString() =>
      'RamadanModeResponse[adaptations=$adaptations, disclaimer=$disclaimer, isRamadan=$isRamadan]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'adaptations'] = this.adaptations;
    json[r'disclaimer'] = this.disclaimer;
    json[r'is_ramadan'] = this.isRamadan;
    return json;
  }

  /// Returns a new [RamadanModeResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RamadanModeResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RamadanModeResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RamadanModeResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RamadanModeResponse(
        adaptations: RamadanAdaptationDto.listFromJson(json[r'adaptations']),
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
        isRamadan: mapValueOfType<bool>(json, r'is_ramadan')!,
      );
    }
    return null;
  }

  static List<RamadanModeResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RamadanModeResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RamadanModeResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RamadanModeResponse> mapFromJson(dynamic json) {
    final map = <String, RamadanModeResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RamadanModeResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RamadanModeResponse-objects as value to a dart map
  static Map<String, List<RamadanModeResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RamadanModeResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RamadanModeResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'adaptations',
    'disclaimer',
    'is_ramadan',
  };
}
