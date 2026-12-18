//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UnlockBlockerDto {
  /// Returns a new [UnlockBlockerDto] instance.
  UnlockBlockerDto({
    required this.code,
    required this.current,
    required this.target,
  });

  /// Machine code (`capacity_cap`, `continuous_target_days`).
  String code;

  /// Current observed value.
  ///
  /// Minimum value: 0
  int current;

  /// Required threshold value.
  ///
  /// Minimum value: 0
  int target;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UnlockBlockerDto &&
          other.code == code &&
          other.current == current &&
          other.target == target;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) + (current.hashCode) + (target.hashCode);

  @override
  String toString() =>
      'UnlockBlockerDto[code=$code, current=$current, target=$target]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'current'] = this.current;
    json[r'target'] = this.target;
    return json;
  }

  /// Returns a new [UnlockBlockerDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UnlockBlockerDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UnlockBlockerDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UnlockBlockerDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UnlockBlockerDto(
        code: mapValueOfType<String>(json, r'code')!,
        current: mapValueOfType<int>(json, r'current')!,
        target: mapValueOfType<int>(json, r'target')!,
      );
    }
    return null;
  }

  static List<UnlockBlockerDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UnlockBlockerDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UnlockBlockerDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UnlockBlockerDto> mapFromJson(dynamic json) {
    final map = <String, UnlockBlockerDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UnlockBlockerDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UnlockBlockerDto-objects as value to a dart map
  static Map<String, List<UnlockBlockerDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UnlockBlockerDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UnlockBlockerDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'current',
    'target',
  };
}
