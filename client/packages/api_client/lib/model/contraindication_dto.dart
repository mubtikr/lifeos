//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ContraindicationDto {
  /// Returns a new [ContraindicationDto] instance.
  ContraindicationDto({
    required this.conditionId,
    required this.conditionName,
    required this.key,
    this.severity,
  });

  /// Originating condition.
  String conditionId;

  /// Human label for the rationale card.
  String conditionName;

  /// Machine key, e.g. `no_high_impact_running`.
  String key;

  /// Condition severity when known.
  String? severity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContraindicationDto &&
          other.conditionId == conditionId &&
          other.conditionName == conditionName &&
          other.key == key &&
          other.severity == severity;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (conditionId.hashCode) +
      (conditionName.hashCode) +
      (key.hashCode) +
      (severity == null ? 0 : severity!.hashCode);

  @override
  String toString() =>
      'ContraindicationDto[conditionId=$conditionId, conditionName=$conditionName, key=$key, severity=$severity]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'condition_id'] = this.conditionId;
    json[r'condition_name'] = this.conditionName;
    json[r'key'] = this.key;
    if (this.severity != null) {
      json[r'severity'] = this.severity;
    } else {
      json[r'severity'] = null;
    }
    return json;
  }

  /// Returns a new [ContraindicationDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ContraindicationDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ContraindicationDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ContraindicationDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ContraindicationDto(
        conditionId: mapValueOfType<String>(json, r'condition_id')!,
        conditionName: mapValueOfType<String>(json, r'condition_name')!,
        key: mapValueOfType<String>(json, r'key')!,
        severity: mapValueOfType<String>(json, r'severity'),
      );
    }
    return null;
  }

  static List<ContraindicationDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ContraindicationDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ContraindicationDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ContraindicationDto> mapFromJson(dynamic json) {
    final map = <String, ContraindicationDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ContraindicationDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ContraindicationDto-objects as value to a dart map
  static Map<String, List<ContraindicationDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ContraindicationDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ContraindicationDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'condition_id',
    'condition_name',
    'key',
  };
}
