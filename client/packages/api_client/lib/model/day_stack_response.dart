//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DayStackResponse {
  /// Returns a new [DayStackResponse] instance.
  DayStackResponse({
    this.conflicts = const [],
    required this.date,
    required this.disclaimer,
    this.proposals = const [],
    this.rippleShifts = const [],
    this.slots = const [],
  });

  /// Conflicts today.
  List<InteractionWarningDto> conflicts;

  /// Evaluated date.
  String date;

  /// Mandatory disclaimer.
  String disclaimer;

  /// Proposed safe stack.
  List<StackProposalDto> proposals;

  /// Shifts caused by a late fasted dose today.
  List<RippleShiftDto> rippleShifts;

  /// Grouped slots.
  List<StackSlotDto> slots;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DayStackResponse &&
          _deepEquality.equals(other.conflicts, conflicts) &&
          other.date == date &&
          other.disclaimer == disclaimer &&
          _deepEquality.equals(other.proposals, proposals) &&
          _deepEquality.equals(other.rippleShifts, rippleShifts) &&
          _deepEquality.equals(other.slots, slots);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (conflicts.hashCode) +
      (date.hashCode) +
      (disclaimer.hashCode) +
      (proposals.hashCode) +
      (rippleShifts.hashCode) +
      (slots.hashCode);

  @override
  String toString() =>
      'DayStackResponse[conflicts=$conflicts, date=$date, disclaimer=$disclaimer, proposals=$proposals, rippleShifts=$rippleShifts, slots=$slots]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'conflicts'] = this.conflicts;
    json[r'date'] = this.date;
    json[r'disclaimer'] = this.disclaimer;
    json[r'proposals'] = this.proposals;
    json[r'ripple_shifts'] = this.rippleShifts;
    json[r'slots'] = this.slots;
    return json;
  }

  /// Returns a new [DayStackResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DayStackResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DayStackResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DayStackResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DayStackResponse(
        conflicts: InteractionWarningDto.listFromJson(json[r'conflicts']),
        date: mapValueOfType<String>(json, r'date')!,
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
        proposals: StackProposalDto.listFromJson(json[r'proposals']),
        rippleShifts: RippleShiftDto.listFromJson(json[r'ripple_shifts']),
        slots: StackSlotDto.listFromJson(json[r'slots']),
      );
    }
    return null;
  }

  static List<DayStackResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DayStackResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DayStackResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DayStackResponse> mapFromJson(dynamic json) {
    final map = <String, DayStackResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DayStackResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DayStackResponse-objects as value to a dart map
  static Map<String, List<DayStackResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DayStackResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DayStackResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'conflicts',
    'date',
    'disclaimer',
    'proposals',
    'ripple_shifts',
    'slots',
  };
}
