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
    this.catalogIndexedAt,
    required this.catalogStatus,
    required this.cost,
    required this.createdAt,
    required this.currency,
    required this.id,
    this.last30dUsageMin,
    this.lastSyncedAt,
    this.nextRenewalDate,
    this.primaryCategoryId,
    required this.providerName,
    this.providerUrl,
    required this.updatedAt,
    required this.usageSource,
  });

  /// Whether active.
  bool active;

  /// Billing cycle.
  String billingCycle;

  /// When the catalog was last indexed.
  String? catalogIndexedAt;

  /// Catalog indexing lifecycle state (`pending` / `indexed` / `failed` / `empty`).
  String catalogStatus;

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

  /// Last successful sync/import instant.
  String? lastSyncedAt;

  /// Next renewal date `YYYY-MM-DD`.
  String? nextRenewalDate;

  /// Optional taxonomy category.
  String? primaryCategoryId;

  /// Provider name.
  String providerName;

  /// Best-known provider website for catalog links.
  String? providerUrl;

  /// RFC 3339 update instant.
  String updatedAt;

  /// Where the usage minutes came from (`estimated` / `telemetry`).
  String usageSource;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionDto &&
          other.active == active &&
          other.billingCycle == billingCycle &&
          other.catalogIndexedAt == catalogIndexedAt &&
          other.catalogStatus == catalogStatus &&
          other.cost == cost &&
          other.createdAt == createdAt &&
          other.currency == currency &&
          other.id == id &&
          other.last30dUsageMin == last30dUsageMin &&
          other.lastSyncedAt == lastSyncedAt &&
          other.nextRenewalDate == nextRenewalDate &&
          other.primaryCategoryId == primaryCategoryId &&
          other.providerName == providerName &&
          other.providerUrl == providerUrl &&
          other.updatedAt == updatedAt &&
          other.usageSource == usageSource;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active.hashCode) +
      (billingCycle.hashCode) +
      (catalogIndexedAt == null ? 0 : catalogIndexedAt!.hashCode) +
      (catalogStatus.hashCode) +
      (cost.hashCode) +
      (createdAt.hashCode) +
      (currency.hashCode) +
      (id.hashCode) +
      (last30dUsageMin == null ? 0 : last30dUsageMin!.hashCode) +
      (lastSyncedAt == null ? 0 : lastSyncedAt!.hashCode) +
      (nextRenewalDate == null ? 0 : nextRenewalDate!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (providerName.hashCode) +
      (providerUrl == null ? 0 : providerUrl!.hashCode) +
      (updatedAt.hashCode) +
      (usageSource.hashCode);

  @override
  String toString() =>
      'SubscriptionDto[active=$active, billingCycle=$billingCycle, catalogIndexedAt=$catalogIndexedAt, catalogStatus=$catalogStatus, cost=$cost, createdAt=$createdAt, currency=$currency, id=$id, last30dUsageMin=$last30dUsageMin, lastSyncedAt=$lastSyncedAt, nextRenewalDate=$nextRenewalDate, primaryCategoryId=$primaryCategoryId, providerName=$providerName, providerUrl=$providerUrl, updatedAt=$updatedAt, usageSource=$usageSource]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active'] = this.active;
    json[r'billing_cycle'] = this.billingCycle;
    if (this.catalogIndexedAt != null) {
      json[r'catalog_indexed_at'] = this.catalogIndexedAt;
    } else {
      json[r'catalog_indexed_at'] = null;
    }
    json[r'catalog_status'] = this.catalogStatus;
    json[r'cost'] = this.cost;
    json[r'created_at'] = this.createdAt;
    json[r'currency'] = this.currency;
    json[r'id'] = this.id;
    if (this.last30dUsageMin != null) {
      json[r'last_30d_usage_min'] = this.last30dUsageMin;
    } else {
      json[r'last_30d_usage_min'] = null;
    }
    if (this.lastSyncedAt != null) {
      json[r'last_synced_at'] = this.lastSyncedAt;
    } else {
      json[r'last_synced_at'] = null;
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
    if (this.providerUrl != null) {
      json[r'provider_url'] = this.providerUrl;
    } else {
      json[r'provider_url'] = null;
    }
    json[r'updated_at'] = this.updatedAt;
    json[r'usage_source'] = this.usageSource;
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
        catalogIndexedAt: mapValueOfType<String>(json, r'catalog_indexed_at'),
        catalogStatus: mapValueOfType<String>(json, r'catalog_status')!,
        cost: mapValueOfType<String>(json, r'cost')!,
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        id: mapValueOfType<String>(json, r'id')!,
        last30dUsageMin: mapValueOfType<String>(json, r'last_30d_usage_min'),
        lastSyncedAt: mapValueOfType<String>(json, r'last_synced_at'),
        nextRenewalDate: mapValueOfType<String>(json, r'next_renewal_date'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        providerName: mapValueOfType<String>(json, r'provider_name')!,
        providerUrl: mapValueOfType<String>(json, r'provider_url'),
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
        usageSource: mapValueOfType<String>(json, r'usage_source')!,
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
    'catalog_status',
    'cost',
    'created_at',
    'currency',
    'id',
    'provider_name',
    'updated_at',
    'usage_source',
  };
}
