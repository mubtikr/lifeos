//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FinanceBudgetDto {
  /// Returns a new [FinanceBudgetDto] instance.
  FinanceBudgetDto({
    required this.currency,
    required this.id,
    this.intentBucket,
    required this.monthlyLimit,
    this.primaryCategoryId,
  });

  /// ISO-4217 code.
  String currency;

  /// Primary key.
  String id;

  /// Bucket the budget applies to.
  String? intentBucket;

  /// Exact monthly limit.
  String monthlyLimit;

  /// Optional category scope.
  String? primaryCategoryId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinanceBudgetDto &&
          other.currency == currency &&
          other.id == id &&
          other.intentBucket == intentBucket &&
          other.monthlyLimit == monthlyLimit &&
          other.primaryCategoryId == primaryCategoryId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (currency.hashCode) +
      (id.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (monthlyLimit.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode);

  @override
  String toString() =>
      'FinanceBudgetDto[currency=$currency, id=$id, intentBucket=$intentBucket, monthlyLimit=$monthlyLimit, primaryCategoryId=$primaryCategoryId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'currency'] = this.currency;
    json[r'id'] = this.id;
    if (this.intentBucket != null) {
      json[r'intent_bucket'] = this.intentBucket;
    } else {
      json[r'intent_bucket'] = null;
    }
    json[r'monthly_limit'] = this.monthlyLimit;
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    return json;
  }

  /// Returns a new [FinanceBudgetDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FinanceBudgetDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FinanceBudgetDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FinanceBudgetDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FinanceBudgetDto(
        currency: mapValueOfType<String>(json, r'currency')!,
        id: mapValueOfType<String>(json, r'id')!,
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        monthlyLimit: mapValueOfType<String>(json, r'monthly_limit')!,
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
      );
    }
    return null;
  }

  static List<FinanceBudgetDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FinanceBudgetDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FinanceBudgetDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FinanceBudgetDto> mapFromJson(dynamic json) {
    final map = <String, FinanceBudgetDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FinanceBudgetDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FinanceBudgetDto-objects as value to a dart map
  static Map<String, List<FinanceBudgetDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FinanceBudgetDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FinanceBudgetDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'currency',
    'id',
    'monthly_limit',
  };
}
