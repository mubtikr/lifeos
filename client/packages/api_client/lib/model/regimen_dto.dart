//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegimenDto {
  /// Returns a new [RegimenDto] instance.
  RegimenDto({
    required this.active,
    this.activeIngredients = const [],
    required this.brandConsistencyRequired,
    this.dosageAmount,
    this.dosageUnit,
    this.estimatedPackCostEgp,
    this.fastedBufferMin,
    this.foodRule,
    required this.id,
    required this.name,
    this.packSize,
    this.pillsRemaining,
    this.primaryCategoryId,
    this.refillThresholdDays,
    required this.regimenType,
    this.timingAnchor,
  });

  /// Active flag.
  bool active;

  /// Normalized active-ingredient tags.
  List<String> activeIngredients;

  /// Brand-consistency flag.
  bool brandConsistencyRequired;

  /// Dose amount as decimal string.
  String? dosageAmount;

  /// Dose unit.
  String? dosageUnit;

  /// Estimated pack cost in EGP as decimal string.
  String? estimatedPackCostEgp;

  /// Fasted buffer minutes.
  int? fastedBufferMin;

  /// Food rule.
  String? foodRule;

  /// Primary key.
  String id;

  /// Human label.
  String name;

  /// Pack size.
  int? packSize;

  /// Remaining pills.
  int? pillsRemaining;

  /// Optional category tag.
  String? primaryCategoryId;

  /// Refill threshold in days.
  int? refillThresholdDays;

  /// `prescription_critical` | `daily_supplement` | `temporary_course` | `as_needed_prn`.
  String regimenType;

  /// Timing anchor.
  String? timingAnchor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegimenDto &&
          other.active == active &&
          _deepEquality.equals(other.activeIngredients, activeIngredients) &&
          other.brandConsistencyRequired == brandConsistencyRequired &&
          other.dosageAmount == dosageAmount &&
          other.dosageUnit == dosageUnit &&
          other.estimatedPackCostEgp == estimatedPackCostEgp &&
          other.fastedBufferMin == fastedBufferMin &&
          other.foodRule == foodRule &&
          other.id == id &&
          other.name == name &&
          other.packSize == packSize &&
          other.pillsRemaining == pillsRemaining &&
          other.primaryCategoryId == primaryCategoryId &&
          other.refillThresholdDays == refillThresholdDays &&
          other.regimenType == regimenType &&
          other.timingAnchor == timingAnchor;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active.hashCode) +
      (activeIngredients.hashCode) +
      (brandConsistencyRequired.hashCode) +
      (dosageAmount == null ? 0 : dosageAmount!.hashCode) +
      (dosageUnit == null ? 0 : dosageUnit!.hashCode) +
      (estimatedPackCostEgp == null ? 0 : estimatedPackCostEgp!.hashCode) +
      (fastedBufferMin == null ? 0 : fastedBufferMin!.hashCode) +
      (foodRule == null ? 0 : foodRule!.hashCode) +
      (id.hashCode) +
      (name.hashCode) +
      (packSize == null ? 0 : packSize!.hashCode) +
      (pillsRemaining == null ? 0 : pillsRemaining!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (refillThresholdDays == null ? 0 : refillThresholdDays!.hashCode) +
      (regimenType.hashCode) +
      (timingAnchor == null ? 0 : timingAnchor!.hashCode);

  @override
  String toString() =>
      'RegimenDto[active=$active, activeIngredients=$activeIngredients, brandConsistencyRequired=$brandConsistencyRequired, dosageAmount=$dosageAmount, dosageUnit=$dosageUnit, estimatedPackCostEgp=$estimatedPackCostEgp, fastedBufferMin=$fastedBufferMin, foodRule=$foodRule, id=$id, name=$name, packSize=$packSize, pillsRemaining=$pillsRemaining, primaryCategoryId=$primaryCategoryId, refillThresholdDays=$refillThresholdDays, regimenType=$regimenType, timingAnchor=$timingAnchor]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active'] = this.active;
    json[r'active_ingredients'] = this.activeIngredients;
    json[r'brand_consistency_required'] = this.brandConsistencyRequired;
    if (this.dosageAmount != null) {
      json[r'dosage_amount'] = this.dosageAmount;
    } else {
      json[r'dosage_amount'] = null;
    }
    if (this.dosageUnit != null) {
      json[r'dosage_unit'] = this.dosageUnit;
    } else {
      json[r'dosage_unit'] = null;
    }
    if (this.estimatedPackCostEgp != null) {
      json[r'estimated_pack_cost_egp'] = this.estimatedPackCostEgp;
    } else {
      json[r'estimated_pack_cost_egp'] = null;
    }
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
    json[r'id'] = this.id;
    json[r'name'] = this.name;
    if (this.packSize != null) {
      json[r'pack_size'] = this.packSize;
    } else {
      json[r'pack_size'] = null;
    }
    if (this.pillsRemaining != null) {
      json[r'pills_remaining'] = this.pillsRemaining;
    } else {
      json[r'pills_remaining'] = null;
    }
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    if (this.refillThresholdDays != null) {
      json[r'refill_threshold_days'] = this.refillThresholdDays;
    } else {
      json[r'refill_threshold_days'] = null;
    }
    json[r'regimen_type'] = this.regimenType;
    if (this.timingAnchor != null) {
      json[r'timing_anchor'] = this.timingAnchor;
    } else {
      json[r'timing_anchor'] = null;
    }
    return json;
  }

  /// Returns a new [RegimenDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegimenDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RegimenDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RegimenDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RegimenDto(
        active: mapValueOfType<bool>(json, r'active')!,
        activeIngredients: json[r'active_ingredients'] is Iterable
            ? (json[r'active_ingredients'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        brandConsistencyRequired:
            mapValueOfType<bool>(json, r'brand_consistency_required')!,
        dosageAmount: mapValueOfType<String>(json, r'dosage_amount'),
        dosageUnit: mapValueOfType<String>(json, r'dosage_unit'),
        estimatedPackCostEgp:
            mapValueOfType<String>(json, r'estimated_pack_cost_egp'),
        fastedBufferMin: mapValueOfType<int>(json, r'fasted_buffer_min'),
        foodRule: mapValueOfType<String>(json, r'food_rule'),
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
        packSize: mapValueOfType<int>(json, r'pack_size'),
        pillsRemaining: mapValueOfType<int>(json, r'pills_remaining'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        refillThresholdDays:
            mapValueOfType<int>(json, r'refill_threshold_days'),
        regimenType: mapValueOfType<String>(json, r'regimen_type')!,
        timingAnchor: mapValueOfType<String>(json, r'timing_anchor'),
      );
    }
    return null;
  }

  static List<RegimenDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RegimenDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegimenDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegimenDto> mapFromJson(dynamic json) {
    final map = <String, RegimenDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegimenDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegimenDto-objects as value to a dart map
  static Map<String, List<RegimenDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RegimenDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegimenDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'active',
    'active_ingredients',
    'brand_consistency_required',
    'id',
    'name',
    'regimen_type',
  };
}
