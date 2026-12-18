//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssetDto {
  /// Returns a new [AssetDto] instance.
  AssetDto({
    required this.assetBehavior,
    required this.assetClass,
    required this.createdAt,
    required this.id,
    this.lastValuedAt,
    required this.liquidityTier,
    this.make,
    this.marketValueHigh,
    this.marketValueLow,
    this.marketValueMedian,
    required this.metadata,
    this.model,
    required this.moneyPit,
    required this.monthlyTco,
    this.nextMaintenance,
    this.purchasePrice,
    this.sourceUrls = const [],
    required this.trailing12mRepairs,
    required this.updatedAt,
    this.year,
  });

  /// Economic behavior.
  String assetBehavior;

  /// Asset class (`vehicle`, `real_estate`, `hardware`, `investments`, `digital_ip`).
  String assetClass;

  /// Creation instant.
  DateTime createdAt;

  /// Asset id.
  String id;

  /// Last valuation instant.
  DateTime? lastValuedAt;

  /// Liquidity tier.
  String liquidityTier;

  /// Make / issuer / brand.
  String? make;

  /// Live fair-market high.
  String? marketValueHigh;

  /// Live fair-market low.
  String? marketValueLow;

  /// Live fair-market median.
  String? marketValueMedian;

  /// Class-specific metadata (trim, mileage, city, area_sqm, gold grams/karat, ...).
  Object metadata;

  /// Model / instrument / title.
  String? model;

  /// Money-Pit alert.
  MoneyPitDto moneyPit;

  /// Current monthly TCO.
  String monthlyTco;

  /// Next preventive maintenance schedule.
  MaintenanceDto? nextMaintenance;

  /// Purchase price in EGP.
  String? purchasePrice;

  /// Clickable source URLs of the latest valuation.
  List<String> sourceUrls;

  /// Trailing 12-month repair total.
  String trailing12mRepairs;

  /// Last update instant.
  DateTime updatedAt;

  /// Model year.
  int? year;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssetDto &&
          other.assetBehavior == assetBehavior &&
          other.assetClass == assetClass &&
          other.createdAt == createdAt &&
          other.id == id &&
          other.lastValuedAt == lastValuedAt &&
          other.liquidityTier == liquidityTier &&
          other.make == make &&
          other.marketValueHigh == marketValueHigh &&
          other.marketValueLow == marketValueLow &&
          other.marketValueMedian == marketValueMedian &&
          other.metadata == metadata &&
          other.model == model &&
          other.moneyPit == moneyPit &&
          other.monthlyTco == monthlyTco &&
          other.nextMaintenance == nextMaintenance &&
          other.purchasePrice == purchasePrice &&
          _deepEquality.equals(other.sourceUrls, sourceUrls) &&
          other.trailing12mRepairs == trailing12mRepairs &&
          other.updatedAt == updatedAt &&
          other.year == year;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (assetBehavior.hashCode) +
      (assetClass.hashCode) +
      (createdAt.hashCode) +
      (id.hashCode) +
      (lastValuedAt == null ? 0 : lastValuedAt!.hashCode) +
      (liquidityTier.hashCode) +
      (make == null ? 0 : make!.hashCode) +
      (marketValueHigh == null ? 0 : marketValueHigh!.hashCode) +
      (marketValueLow == null ? 0 : marketValueLow!.hashCode) +
      (marketValueMedian == null ? 0 : marketValueMedian!.hashCode) +
      (metadata.hashCode) +
      (model == null ? 0 : model!.hashCode) +
      (moneyPit.hashCode) +
      (monthlyTco.hashCode) +
      (nextMaintenance == null ? 0 : nextMaintenance!.hashCode) +
      (purchasePrice == null ? 0 : purchasePrice!.hashCode) +
      (sourceUrls.hashCode) +
      (trailing12mRepairs.hashCode) +
      (updatedAt.hashCode) +
      (year == null ? 0 : year!.hashCode);

  @override
  String toString() =>
      'AssetDto[assetBehavior=$assetBehavior, assetClass=$assetClass, createdAt=$createdAt, id=$id, lastValuedAt=$lastValuedAt, liquidityTier=$liquidityTier, make=$make, marketValueHigh=$marketValueHigh, marketValueLow=$marketValueLow, marketValueMedian=$marketValueMedian, metadata=$metadata, model=$model, moneyPit=$moneyPit, monthlyTco=$monthlyTco, nextMaintenance=$nextMaintenance, purchasePrice=$purchasePrice, sourceUrls=$sourceUrls, trailing12mRepairs=$trailing12mRepairs, updatedAt=$updatedAt, year=$year]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'asset_behavior'] = this.assetBehavior;
    json[r'asset_class'] = this.assetClass;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'id'] = this.id;
    if (this.lastValuedAt != null) {
      json[r'last_valued_at'] = this.lastValuedAt!.toUtc().toIso8601String();
    } else {
      json[r'last_valued_at'] = null;
    }
    json[r'liquidity_tier'] = this.liquidityTier;
    if (this.make != null) {
      json[r'make'] = this.make;
    } else {
      json[r'make'] = null;
    }
    if (this.marketValueHigh != null) {
      json[r'market_value_high'] = this.marketValueHigh;
    } else {
      json[r'market_value_high'] = null;
    }
    if (this.marketValueLow != null) {
      json[r'market_value_low'] = this.marketValueLow;
    } else {
      json[r'market_value_low'] = null;
    }
    if (this.marketValueMedian != null) {
      json[r'market_value_median'] = this.marketValueMedian;
    } else {
      json[r'market_value_median'] = null;
    }
    json[r'metadata'] = this.metadata;
    if (this.model != null) {
      json[r'model'] = this.model;
    } else {
      json[r'model'] = null;
    }
    json[r'money_pit'] = this.moneyPit;
    json[r'monthly_tco'] = this.monthlyTco;
    if (this.nextMaintenance != null) {
      json[r'next_maintenance'] = this.nextMaintenance;
    } else {
      json[r'next_maintenance'] = null;
    }
    if (this.purchasePrice != null) {
      json[r'purchase_price'] = this.purchasePrice;
    } else {
      json[r'purchase_price'] = null;
    }
    json[r'source_urls'] = this.sourceUrls;
    json[r'trailing_12m_repairs'] = this.trailing12mRepairs;
    json[r'updated_at'] = this.updatedAt.toUtc().toIso8601String();
    if (this.year != null) {
      json[r'year'] = this.year;
    } else {
      json[r'year'] = null;
    }
    return json;
  }

  /// Returns a new [AssetDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssetDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AssetDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AssetDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AssetDto(
        assetBehavior: mapValueOfType<String>(json, r'asset_behavior')!,
        assetClass: mapValueOfType<String>(json, r'asset_class')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        lastValuedAt: mapDateTime(json, r'last_valued_at', r''),
        liquidityTier: mapValueOfType<String>(json, r'liquidity_tier')!,
        make: mapValueOfType<String>(json, r'make'),
        marketValueHigh: mapValueOfType<String>(json, r'market_value_high'),
        marketValueLow: mapValueOfType<String>(json, r'market_value_low'),
        marketValueMedian: mapValueOfType<String>(json, r'market_value_median'),
        metadata: mapValueOfType<Object>(json, r'metadata')!,
        model: mapValueOfType<String>(json, r'model'),
        moneyPit: MoneyPitDto.fromJson(json[r'money_pit'])!,
        monthlyTco: mapValueOfType<String>(json, r'monthly_tco')!,
        nextMaintenance: MaintenanceDto.fromJson(json[r'next_maintenance']),
        purchasePrice: mapValueOfType<String>(json, r'purchase_price'),
        sourceUrls: json[r'source_urls'] is Iterable
            ? (json[r'source_urls'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        trailing12mRepairs:
            mapValueOfType<String>(json, r'trailing_12m_repairs')!,
        updatedAt: mapDateTime(json, r'updated_at', r'')!,
        year: mapValueOfType<int>(json, r'year'),
      );
    }
    return null;
  }

  static List<AssetDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AssetDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssetDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssetDto> mapFromJson(dynamic json) {
    final map = <String, AssetDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssetDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssetDto-objects as value to a dart map
  static Map<String, List<AssetDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AssetDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssetDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'asset_behavior',
    'asset_class',
    'created_at',
    'id',
    'liquidity_tier',
    'metadata',
    'money_pit',
    'monthly_tco',
    'source_urls',
    'trailing_12m_repairs',
    'updated_at',
  };
}
