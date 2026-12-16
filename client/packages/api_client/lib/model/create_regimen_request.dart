//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateRegimenRequest {
  /// Returns a new [CreateRegimenRequest] instance.
  CreateRegimenRequest({
    this.active,
    this.activeIngredients = const [],
    this.brandConsistencyRequired,
    this.dosageAmount,
    this.dosageUnit,
    this.estimatedPackCostEgp,
    this.fastedBufferMin,
    this.foodRule,
    required this.name,
    this.packSize,
    this.pillsRemaining,
    this.primaryCategoryId,
    this.refillThresholdDays,
    required this.regimenType,
    this.timingAnchor,
  });

  /// Active flag (defaults to true).
  bool? active;

  /// Active-ingredient tags (normalized server-side).
  List<String>? activeIngredients;

  /// Brand-consistency note flag.
  bool? brandConsistencyRequired;

  /// Dose amount as a decimal string (`NUMERIC(10,3)`).
  String? dosageAmount;

  /// Dose unit, e.g. \"mcg\".
  String? dosageUnit;

  /// Estimated pack cost in EGP as a decimal string (`NUMERIC(18,4)`).
  String? estimatedPackCostEgp;

  /// Fasted buffer minutes (30–60, default 45).
  int? fastedBufferMin;

  /// `empty_stomach` | `with_meal` | `with_fatty_meal` | `any`.
  String? foodRule;

  /// Human label, e.g. \"Levothyroxine 50mcg\".
  String name;

  /// Pack size.
  int? packSize;

  /// Remaining pill inventory.
  int? pillsRemaining;

  /// Optional Module 1 category tag.
  String? primaryCategoryId;

  /// Refill threshold in days (default 7).
  int? refillThresholdDays;

  /// `prescription_critical` | `daily_supplement` | `temporary_course` | `as_needed_prn`.
  String regimenType;

  /// Timing anchor (see `TimingAnchor` vocabulary).
  String? timingAnchor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateRegimenRequest &&
          other.active == active &&
          _deepEquality.equals(other.activeIngredients, activeIngredients) &&
          other.brandConsistencyRequired == brandConsistencyRequired &&
          other.dosageAmount == dosageAmount &&
          other.dosageUnit == dosageUnit &&
          other.estimatedPackCostEgp == estimatedPackCostEgp &&
          other.fastedBufferMin == fastedBufferMin &&
          other.foodRule == foodRule &&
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
      (active == null ? 0 : active!.hashCode) +
      (activeIngredients == null ? 0 : activeIngredients!.hashCode) +
      (brandConsistencyRequired == null
          ? 0
          : brandConsistencyRequired!.hashCode) +
      (dosageAmount == null ? 0 : dosageAmount!.hashCode) +
      (dosageUnit == null ? 0 : dosageUnit!.hashCode) +
      (estimatedPackCostEgp == null ? 0 : estimatedPackCostEgp!.hashCode) +
      (fastedBufferMin == null ? 0 : fastedBufferMin!.hashCode) +
      (foodRule == null ? 0 : foodRule!.hashCode) +
      (name.hashCode) +
      (packSize == null ? 0 : packSize!.hashCode) +
      (pillsRemaining == null ? 0 : pillsRemaining!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (refillThresholdDays == null ? 0 : refillThresholdDays!.hashCode) +
      (regimenType.hashCode) +
      (timingAnchor == null ? 0 : timingAnchor!.hashCode);

  @override
  String toString() =>
      'CreateRegimenRequest[active=$active, activeIngredients=$activeIngredients, brandConsistencyRequired=$brandConsistencyRequired, dosageAmount=$dosageAmount, dosageUnit=$dosageUnit, estimatedPackCostEgp=$estimatedPackCostEgp, fastedBufferMin=$fastedBufferMin, foodRule=$foodRule, name=$name, packSize=$packSize, pillsRemaining=$pillsRemaining, primaryCategoryId=$primaryCategoryId, refillThresholdDays=$refillThresholdDays, regimenType=$regimenType, timingAnchor=$timingAnchor]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.active != null) {
      json[r'active'] = this.active;
    } else {
      json[r'active'] = null;
    }
    if (this.activeIngredients != null) {
      json[r'active_ingredients'] = this.activeIngredients;
    } else {
      json[r'active_ingredients'] = null;
    }
    if (this.brandConsistencyRequired != null) {
      json[r'brand_consistency_required'] = this.brandConsistencyRequired;
    } else {
      json[r'brand_consistency_required'] = null;
    }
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

  /// Returns a new [CreateRegimenRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateRegimenRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateRegimenRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateRegimenRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateRegimenRequest(
        active: mapValueOfType<bool>(json, r'active'),
        activeIngredients: json[r'active_ingredients'] is Iterable
            ? (json[r'active_ingredients'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        brandConsistencyRequired:
            mapValueOfType<bool>(json, r'brand_consistency_required'),
        dosageAmount: mapValueOfType<String>(json, r'dosage_amount'),
        dosageUnit: mapValueOfType<String>(json, r'dosage_unit'),
        estimatedPackCostEgp:
            mapValueOfType<String>(json, r'estimated_pack_cost_egp'),
        fastedBufferMin: mapValueOfType<int>(json, r'fasted_buffer_min'),
        foodRule: mapValueOfType<String>(json, r'food_rule'),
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

  static List<CreateRegimenRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateRegimenRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateRegimenRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateRegimenRequest> mapFromJson(dynamic json) {
    final map = <String, CreateRegimenRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateRegimenRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateRegimenRequest-objects as value to a dart map
  static Map<String, List<CreateRegimenRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateRegimenRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateRegimenRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'regimen_type',
  };
}
