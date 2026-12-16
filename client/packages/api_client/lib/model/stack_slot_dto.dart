//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StackSlotDto {
  /// Returns a new [StackSlotDto] instance.
  StackSlotDto({
    this.activeIngredients = const [],
    this.fastedBufferMin,
    this.foodRule,
    required this.group,
    required this.name,
    this.pillsRemaining,
    required this.regimenId,
    required this.regimenType,
    this.scheduledFor,
    required this.shiftedByConflict,
    this.status,
    this.timingAnchor,
  });

  /// Active ingredients.
  List<String> activeIngredients;

  /// Fasted buffer minutes.
  int? fastedBufferMin;

  /// Food rule.
  String? foodRule;

  /// Group label.
  String group;

  /// Human label.
  String name;

  /// Remaining pills.
  int? pillsRemaining;

  /// Owning regimen.
  String regimenId;

  /// Urgency tier.
  String regimenType;

  /// Resolved scheduled instant.
  String? scheduledFor;

  /// True when a conflict shifted this slot.
  bool shiftedByConflict;

  /// Logged status today when present.
  String? status;

  /// Timing anchor.
  String? timingAnchor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StackSlotDto &&
          _deepEquality.equals(other.activeIngredients, activeIngredients) &&
          other.fastedBufferMin == fastedBufferMin &&
          other.foodRule == foodRule &&
          other.group == group &&
          other.name == name &&
          other.pillsRemaining == pillsRemaining &&
          other.regimenId == regimenId &&
          other.regimenType == regimenType &&
          other.scheduledFor == scheduledFor &&
          other.shiftedByConflict == shiftedByConflict &&
          other.status == status &&
          other.timingAnchor == timingAnchor;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (activeIngredients.hashCode) +
      (fastedBufferMin == null ? 0 : fastedBufferMin!.hashCode) +
      (foodRule == null ? 0 : foodRule!.hashCode) +
      (group.hashCode) +
      (name.hashCode) +
      (pillsRemaining == null ? 0 : pillsRemaining!.hashCode) +
      (regimenId.hashCode) +
      (regimenType.hashCode) +
      (scheduledFor == null ? 0 : scheduledFor!.hashCode) +
      (shiftedByConflict.hashCode) +
      (status == null ? 0 : status!.hashCode) +
      (timingAnchor == null ? 0 : timingAnchor!.hashCode);

  @override
  String toString() =>
      'StackSlotDto[activeIngredients=$activeIngredients, fastedBufferMin=$fastedBufferMin, foodRule=$foodRule, group=$group, name=$name, pillsRemaining=$pillsRemaining, regimenId=$regimenId, regimenType=$regimenType, scheduledFor=$scheduledFor, shiftedByConflict=$shiftedByConflict, status=$status, timingAnchor=$timingAnchor]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active_ingredients'] = this.activeIngredients;
    if (this.fastedBufferMin != null) {
      json[r'fasted_buffer_min'] = this.fastedBufferMin;
    } else {
      json[r'fasted_buffer_min'] = null;
    }
    if (this.foodRule != null) {
      json[r'food_rule'] = this.foodRule;
    } else {
      json[r'food_rule'] = null;
    }
    json[r'group'] = this.group;
    json[r'name'] = this.name;
    if (this.pillsRemaining != null) {
      json[r'pills_remaining'] = this.pillsRemaining;
    } else {
      json[r'pills_remaining'] = null;
    }
    json[r'regimen_id'] = this.regimenId;
    json[r'regimen_type'] = this.regimenType;
    if (this.scheduledFor != null) {
      json[r'scheduled_for'] = this.scheduledFor;
    } else {
      json[r'scheduled_for'] = null;
    }
    json[r'shifted_by_conflict'] = this.shiftedByConflict;
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    if (this.timingAnchor != null) {
      json[r'timing_anchor'] = this.timingAnchor;
    } else {
      json[r'timing_anchor'] = null;
    }
    return json;
  }

  /// Returns a new [StackSlotDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StackSlotDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "StackSlotDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "StackSlotDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return StackSlotDto(
        activeIngredients: json[r'active_ingredients'] is Iterable
            ? (json[r'active_ingredients'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        fastedBufferMin: mapValueOfType<int>(json, r'fasted_buffer_min'),
        foodRule: mapValueOfType<String>(json, r'food_rule'),
        group: mapValueOfType<String>(json, r'group')!,
        name: mapValueOfType<String>(json, r'name')!,
        pillsRemaining: mapValueOfType<int>(json, r'pills_remaining'),
        regimenId: mapValueOfType<String>(json, r'regimen_id')!,
        regimenType: mapValueOfType<String>(json, r'regimen_type')!,
        scheduledFor: mapValueOfType<String>(json, r'scheduled_for'),
        shiftedByConflict: mapValueOfType<bool>(json, r'shifted_by_conflict')!,
        status: mapValueOfType<String>(json, r'status'),
        timingAnchor: mapValueOfType<String>(json, r'timing_anchor'),
      );
    }
    return null;
  }

  static List<StackSlotDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StackSlotDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StackSlotDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StackSlotDto> mapFromJson(dynamic json) {
    final map = <String, StackSlotDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StackSlotDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StackSlotDto-objects as value to a dart map
  static Map<String, List<StackSlotDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StackSlotDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StackSlotDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'active_ingredients',
    'group',
    'name',
    'regimen_id',
    'regimen_type',
    'shifted_by_conflict',
  };
}
