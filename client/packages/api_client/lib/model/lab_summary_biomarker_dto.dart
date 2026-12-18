//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LabSummaryBiomarkerDto {
  /// Returns a new [LabSummaryBiomarkerDto] instance.
  LabSummaryBiomarkerDto({
    required this.biomarkerKey,
    this.nextDueDate,
    this.notes,
    this.panelName,
    this.refHigh,
    this.refLow,
    this.testedAt,
    this.unit,
    this.value,
  });

  /// Normalized biomarker key.
  String biomarkerKey;

  /// Next due date (`YYYY-MM-DD`).
  String? nextDueDate;

  /// Optional notes.
  String? notes;

  /// Panel name.
  String? panelName;

  /// Upper reference bound.
  String? refHigh;

  /// Lower reference bound.
  String? refLow;

  /// Test instant (RFC3339).
  String? testedAt;

  /// Unit label.
  String? unit;

  /// Measured value.
  String? value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LabSummaryBiomarkerDto &&
          other.biomarkerKey == biomarkerKey &&
          other.nextDueDate == nextDueDate &&
          other.notes == notes &&
          other.panelName == panelName &&
          other.refHigh == refHigh &&
          other.refLow == refLow &&
          other.testedAt == testedAt &&
          other.unit == unit &&
          other.value == value;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (biomarkerKey.hashCode) +
      (nextDueDate == null ? 0 : nextDueDate!.hashCode) +
      (notes == null ? 0 : notes!.hashCode) +
      (panelName == null ? 0 : panelName!.hashCode) +
      (refHigh == null ? 0 : refHigh!.hashCode) +
      (refLow == null ? 0 : refLow!.hashCode) +
      (testedAt == null ? 0 : testedAt!.hashCode) +
      (unit == null ? 0 : unit!.hashCode) +
      (value == null ? 0 : value!.hashCode);

  @override
  String toString() =>
      'LabSummaryBiomarkerDto[biomarkerKey=$biomarkerKey, nextDueDate=$nextDueDate, notes=$notes, panelName=$panelName, refHigh=$refHigh, refLow=$refLow, testedAt=$testedAt, unit=$unit, value=$value]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'biomarker_key'] = this.biomarkerKey;
    if (this.nextDueDate != null) {
      json[r'next_due_date'] = this.nextDueDate;
    } else {
      json[r'next_due_date'] = null;
    }
    if (this.notes != null) {
      json[r'notes'] = this.notes;
    } else {
      json[r'notes'] = null;
    }
    if (this.panelName != null) {
      json[r'panel_name'] = this.panelName;
    } else {
      json[r'panel_name'] = null;
    }
    if (this.refHigh != null) {
      json[r'ref_high'] = this.refHigh;
    } else {
      json[r'ref_high'] = null;
    }
    if (this.refLow != null) {
      json[r'ref_low'] = this.refLow;
    } else {
      json[r'ref_low'] = null;
    }
    if (this.testedAt != null) {
      json[r'tested_at'] = this.testedAt;
    } else {
      json[r'tested_at'] = null;
    }
    if (this.unit != null) {
      json[r'unit'] = this.unit;
    } else {
      json[r'unit'] = null;
    }
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
    return json;
  }

  /// Returns a new [LabSummaryBiomarkerDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LabSummaryBiomarkerDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LabSummaryBiomarkerDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LabSummaryBiomarkerDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LabSummaryBiomarkerDto(
        biomarkerKey: mapValueOfType<String>(json, r'biomarker_key')!,
        nextDueDate: mapValueOfType<String>(json, r'next_due_date'),
        notes: mapValueOfType<String>(json, r'notes'),
        panelName: mapValueOfType<String>(json, r'panel_name'),
        refHigh: mapValueOfType<String>(json, r'ref_high'),
        refLow: mapValueOfType<String>(json, r'ref_low'),
        testedAt: mapValueOfType<String>(json, r'tested_at'),
        unit: mapValueOfType<String>(json, r'unit'),
        value: mapValueOfType<String>(json, r'value'),
      );
    }
    return null;
  }

  static List<LabSummaryBiomarkerDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LabSummaryBiomarkerDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LabSummaryBiomarkerDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LabSummaryBiomarkerDto> mapFromJson(dynamic json) {
    final map = <String, LabSummaryBiomarkerDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LabSummaryBiomarkerDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LabSummaryBiomarkerDto-objects as value to a dart map
  static Map<String, List<LabSummaryBiomarkerDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LabSummaryBiomarkerDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LabSummaryBiomarkerDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'biomarker_key',
  };
}
