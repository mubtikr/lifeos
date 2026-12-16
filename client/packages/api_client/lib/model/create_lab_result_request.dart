//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateLabResultRequest {
  /// Returns a new [CreateLabResultRequest] instance.
  CreateLabResultRequest({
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

  /// Biomarker key, e.g. \"tsh\", \"free_t4\", \"vitamin_d\".
  String biomarkerKey;

  /// ISO date `YYYY-MM-DD` for the next due test.
  String? nextDueDate;

  /// Notes.
  String? notes;

  /// Panel name, e.g. \"Thyroid Panel\".
  String? panelName;

  /// Upper reference bound.
  String? refHigh;

  /// Lower reference bound.
  String? refLow;

  /// ISO-8601 test instant.
  String? testedAt;

  /// Unit label.
  String? unit;

  /// Value as a decimal string (`NUMERIC(12,4)`).
  String? value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateLabResultRequest &&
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
      'CreateLabResultRequest[biomarkerKey=$biomarkerKey, nextDueDate=$nextDueDate, notes=$notes, panelName=$panelName, refHigh=$refHigh, refLow=$refLow, testedAt=$testedAt, unit=$unit, value=$value]';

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

  /// Returns a new [CreateLabResultRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateLabResultRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateLabResultRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateLabResultRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateLabResultRequest(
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

  static List<CreateLabResultRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateLabResultRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateLabResultRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateLabResultRequest> mapFromJson(dynamic json) {
    final map = <String, CreateLabResultRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateLabResultRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateLabResultRequest-objects as value to a dart map
  static Map<String, List<CreateLabResultRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateLabResultRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateLabResultRequest.listFromJson(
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
