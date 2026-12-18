//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConditionSchemaOptionDto {
  /// Returns a new [ConditionSchemaOptionDto] instance.
  ConditionSchemaOptionDto({
    required this.labelAr,
    required this.labelEn,
    required this.value,
  });

  /// Arabic label.
  String labelAr;

  /// English label.
  String labelEn;

  /// Machine value stored on the condition.
  String value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConditionSchemaOptionDto &&
          other.labelAr == labelAr &&
          other.labelEn == labelEn &&
          other.value == value;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (labelAr.hashCode) + (labelEn.hashCode) + (value.hashCode);

  @override
  String toString() =>
      'ConditionSchemaOptionDto[labelAr=$labelAr, labelEn=$labelEn, value=$value]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'label_ar'] = this.labelAr;
    json[r'label_en'] = this.labelEn;
    json[r'value'] = this.value;
    return json;
  }

  /// Returns a new [ConditionSchemaOptionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConditionSchemaOptionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ConditionSchemaOptionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ConditionSchemaOptionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ConditionSchemaOptionDto(
        labelAr: mapValueOfType<String>(json, r'label_ar')!,
        labelEn: mapValueOfType<String>(json, r'label_en')!,
        value: mapValueOfType<String>(json, r'value')!,
      );
    }
    return null;
  }

  static List<ConditionSchemaOptionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ConditionSchemaOptionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConditionSchemaOptionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConditionSchemaOptionDto> mapFromJson(dynamic json) {
    final map = <String, ConditionSchemaOptionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConditionSchemaOptionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConditionSchemaOptionDto-objects as value to a dart map
  static Map<String, List<ConditionSchemaOptionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ConditionSchemaOptionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConditionSchemaOptionDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'label_ar',
    'label_en',
    'value',
  };
}
