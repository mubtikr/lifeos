//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReadinessAnomalyDto {
  /// Returns a new [ReadinessAnomalyDto] instance.
  ReadinessAnomalyDto({
    required this.code,
    required this.params,
  });

  /// Machine code.
  String code;

  Object? params;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadinessAnomalyDto &&
          other.code == code &&
          other.params == params;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) + (params == null ? 0 : params!.hashCode);

  @override
  String toString() => 'ReadinessAnomalyDto[code=$code, params=$params]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    if (this.params != null) {
      json[r'params'] = this.params;
    } else {
      json[r'params'] = null;
    }
    return json;
  }

  /// Returns a new [ReadinessAnomalyDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReadinessAnomalyDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ReadinessAnomalyDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ReadinessAnomalyDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ReadinessAnomalyDto(
        code: mapValueOfType<String>(json, r'code')!,
        params: mapValueOfType<Object>(json, r'params'),
      );
    }
    return null;
  }

  static List<ReadinessAnomalyDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ReadinessAnomalyDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReadinessAnomalyDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReadinessAnomalyDto> mapFromJson(dynamic json) {
    final map = <String, ReadinessAnomalyDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReadinessAnomalyDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReadinessAnomalyDto-objects as value to a dart map
  static Map<String, List<ReadinessAnomalyDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ReadinessAnomalyDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReadinessAnomalyDto.listFromJson(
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
    'params',
  };
}
