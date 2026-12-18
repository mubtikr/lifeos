//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LabSummaryPatientDto {
  /// Returns a new [LabSummaryPatientDto] instance.
  LabSummaryPatientDto({
    this.name,
    required this.userId,
  });

  /// Optional patient display name (not stored by this endpoint).
  String? name;

  /// Owner user id.
  String userId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LabSummaryPatientDto &&
          other.name == name &&
          other.userId == userId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name == null ? 0 : name!.hashCode) + (userId.hashCode);

  @override
  String toString() => 'LabSummaryPatientDto[name=$name, userId=$userId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    json[r'user_id'] = this.userId;
    return json;
  }

  /// Returns a new [LabSummaryPatientDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LabSummaryPatientDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LabSummaryPatientDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LabSummaryPatientDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LabSummaryPatientDto(
        name: mapValueOfType<String>(json, r'name'),
        userId: mapValueOfType<String>(json, r'user_id')!,
      );
    }
    return null;
  }

  static List<LabSummaryPatientDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LabSummaryPatientDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LabSummaryPatientDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LabSummaryPatientDto> mapFromJson(dynamic json) {
    final map = <String, LabSummaryPatientDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LabSummaryPatientDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LabSummaryPatientDto-objects as value to a dart map
  static Map<String, List<LabSummaryPatientDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LabSummaryPatientDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LabSummaryPatientDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'user_id',
  };
}
