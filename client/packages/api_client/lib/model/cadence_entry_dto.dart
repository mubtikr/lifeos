//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CadenceEntryDto {
  /// Returns a new [CadenceEntryDto] instance.
  CadenceEntryDto({
    required this.daysOverdue,
    this.daysSinceContact,
    required this.relationship,
    required this.status,
  });

  /// Days past cadence (`0` when not overdue).
  int daysOverdue;

  /// Whole days since the last logged touch.
  int? daysSinceContact;

  /// The relationship view.
  RelationshipDto relationship;

  /// ok | due_soon | breached.
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CadenceEntryDto &&
          other.daysOverdue == daysOverdue &&
          other.daysSinceContact == daysSinceContact &&
          other.relationship == relationship &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (daysOverdue.hashCode) +
      (daysSinceContact == null ? 0 : daysSinceContact!.hashCode) +
      (relationship.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'CadenceEntryDto[daysOverdue=$daysOverdue, daysSinceContact=$daysSinceContact, relationship=$relationship, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'days_overdue'] = this.daysOverdue;
    if (this.daysSinceContact != null) {
      json[r'days_since_contact'] = this.daysSinceContact;
    } else {
      json[r'days_since_contact'] = null;
    }
    json[r'relationship'] = this.relationship;
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [CadenceEntryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CadenceEntryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CadenceEntryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CadenceEntryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CadenceEntryDto(
        daysOverdue: mapValueOfType<int>(json, r'days_overdue')!,
        daysSinceContact: mapValueOfType<int>(json, r'days_since_contact'),
        relationship: RelationshipDto.fromJson(json[r'relationship'])!,
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<CadenceEntryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CadenceEntryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CadenceEntryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CadenceEntryDto> mapFromJson(dynamic json) {
    final map = <String, CadenceEntryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CadenceEntryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CadenceEntryDto-objects as value to a dart map
  static Map<String, List<CadenceEntryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CadenceEntryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CadenceEntryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'days_overdue',
    'relationship',
    'status',
  };
}
