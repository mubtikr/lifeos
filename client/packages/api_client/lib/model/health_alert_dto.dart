//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HealthAlertDto {
  /// Returns a new [HealthAlertDto] instance.
  HealthAlertDto({
    required this.code,
    required this.params,
    required this.severity,
  });

  /// Machine code.
  String code;

  Object? params;

  /// Severity (`info` | `warning` | `critical`).
  String severity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthAlertDto &&
          other.code == code &&
          other.params == params &&
          other.severity == severity;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (params == null ? 0 : params!.hashCode) +
      (severity.hashCode);

  @override
  String toString() =>
      'HealthAlertDto[code=$code, params=$params, severity=$severity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    if (this.params != null) {
      json[r'params'] = this.params;
    } else {
      json[r'params'] = null;
    }
    json[r'severity'] = this.severity;
    return json;
  }

  /// Returns a new [HealthAlertDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HealthAlertDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HealthAlertDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HealthAlertDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HealthAlertDto(
        code: mapValueOfType<String>(json, r'code')!,
        params: mapValueOfType<Object>(json, r'params'),
        severity: mapValueOfType<String>(json, r'severity')!,
      );
    }
    return null;
  }

  static List<HealthAlertDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HealthAlertDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HealthAlertDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HealthAlertDto> mapFromJson(dynamic json) {
    final map = <String, HealthAlertDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HealthAlertDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HealthAlertDto-objects as value to a dart map
  static Map<String, List<HealthAlertDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HealthAlertDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HealthAlertDto.listFromJson(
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
    'severity',
  };
}
