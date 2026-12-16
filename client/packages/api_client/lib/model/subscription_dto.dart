//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubscriptionDto {
  /// Returns a new [SubscriptionDto] instance.
  SubscriptionDto({
    required this.active,
    required this.billingCycle,
    required this.cost,
    required this.createdAt,
    required this.currency,
    required this.id,
    this.last30dUsageMin,
    this.nextRenewalDate,
    this.primaryCategoryId,
    required this.providerName,
    required this.updatedAt,
  });

  /// Whether active.
  bool active;

  /// Billing cycle.
  String billingCycle;

  /// Per-cycle cost decimal string.
  String cost;

  /// RFC 3339 creation instant.
  String createdAt;

  /// ISO-4217 code.
  String currency;

  /// Primary key.
  String id;

  /// Usage minutes over the last 30 days.
  String? last30dUsageMin;

  /// Next renewal date `YYYY-MM-DD`.
  String? nextRenewalDate;

  /// Optional taxonomy category.
  String? primaryCategoryId;

  /// Provider name.
  String providerName;

  /// RFC 3339 update instant.
  String updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionDto &&
          other.active == active &&
          other.billingCycle == billingCycle &&
          other.cost == cost &&
          other.createdAt == createdAt &&
          other.currency == currency &&
          other.id == id &&
          other.last30dUsageMin == last30dUsageMin &&
          other.nextRenewalDate == nextRenewalDate &&
          other.primaryCategoryId == primaryCategoryId &&
          other.providerName == providerName &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active.hashCode) +
      (billingCycle.hashCode) +
      (cost.hashCode) +
      (createdAt.hashCode) +
      (currency.hashCode) +
      (id.hashCode) +
      (last30dUsageMin == null ? 0 : last30dUsageMin!.hashCode) +
      (nextRenewalDate == null ? 0 : nextRenewalDate!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (providerName.hashCode) +
      (updatedAt.hashCode);

  @override
  String toString() =>
      'SubscriptionDto[active=$active, billingCycle=$billingCycle, cost=$cost, createdAt=$createdAt, currency=$currency, id=$id, last30dUsageMin=$last30dUsageMin, nextRenewalDate=$nextRenewalDate, primaryCategoryId=$primaryCategoryId, providerName=$providerName, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active'] = this.active;
    json[r'billing_cycle'] = this.billingCycle;
    json[r'cost'] = this.cost;
    json[r'created_at'] = this.createdAt;
    json[r'currency'] = this.currency;
    json[r'id'] = this.id;
    if (this.last30dUsageMin != null) {
      json[r'last_30d_usage_min'] = this.last30dUsageMin;
    } else {
      json[r'last_30d_usage_min'] = null;
    }
    if (this.nextRenewalDate != null) {
      json[r'next_renewal_date'] = this.nextRenewalDate;
    } else {
      json[r'next_renewal_date'] = null;
    }
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    json[r'provider_name'] = this.providerName;
    json[r'updated_at'] = this.updatedAt;
    return json;
  }

  /// Returns a new [SubscriptionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubscriptionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SubscriptionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SubscriptionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SubscriptionDto(
        active: mapValueOfType<bool>(json, r'active')!,
        billingCycle: mapValueOfType<String>(json, r'billing_cycle')!,
        cost: mapValueOfType<String>(json, r'cost')!,
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        id: mapValueOfType<String>(json, r'id')!,
        last30dUsageMin: mapValueOfType<String>(json, r'last_30d_usage_min'),
        nextRenewalDate: mapValueOfType<String>(json, r'next_renewal_date'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        providerName: mapValueOfType<String>(json, r'provider_name')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
      );
    }
    return null;
  }

  static List<SubscriptionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SubscriptionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubscriptionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubscriptionDto> mapFromJson(dynamic json) {
    final map = <String, SubscriptionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubscriptionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubscriptionDto-objects as value to a dart map
  static Map<String, List<SubscriptionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SubscriptionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubscriptionDto.listFromJson(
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
    'billing_cycle',
    'cost',
    'created_at',
    'currency',
    'id',
    'provider_name',
    'updated_at',
  };
}
