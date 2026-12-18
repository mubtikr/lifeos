//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateAssetRequest {
  /// Returns a new [CreateAssetRequest] instance.
  CreateAssetRequest({
    this.assetBehavior,
    required this.assetClass,
    this.initialMarketListings = const [],
    this.liquidityTier,
    this.make,
    this.metadata,
    this.model,
    this.purchasePrice,
    this.year,
  });

  /// Optional behavior override.
  String? assetBehavior;

  /// Asset class (`vehicle`, `real_estate`, `hardware`, `investments`, `digital_ip`).
  String assetClass;

  /// Optional caller-supplied raw listings for immediate valuation.
  List<MarketListingDto>? initialMarketListings;

  /// Optional liquidity override.
  String? liquidityTier;

  /// Make / issuer / brand.
  String? make;

  /// Class-specific metadata.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  Object? metadata;

  /// Model / instrument / title.
  String? model;

  /// Purchase price in EGP.
  String? purchasePrice;

  /// Model year.
  int? year;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateAssetRequest &&
          other.assetBehavior == assetBehavior &&
          other.assetClass == assetClass &&
          _deepEquality.equals(
              other.initialMarketListings, initialMarketListings) &&
          other.liquidityTier == liquidityTier &&
          other.make == make &&
          other.metadata == metadata &&
          other.model == model &&
          other.purchasePrice == purchasePrice &&
          other.year == year;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (assetBehavior == null ? 0 : assetBehavior!.hashCode) +
      (assetClass.hashCode) +
      (initialMarketListings == null ? 0 : initialMarketListings!.hashCode) +
      (liquidityTier == null ? 0 : liquidityTier!.hashCode) +
      (make == null ? 0 : make!.hashCode) +
      (metadata == null ? 0 : metadata!.hashCode) +
      (model == null ? 0 : model!.hashCode) +
      (purchasePrice == null ? 0 : purchasePrice!.hashCode) +
      (year == null ? 0 : year!.hashCode);

  @override
  String toString() =>
      'CreateAssetRequest[assetBehavior=$assetBehavior, assetClass=$assetClass, initialMarketListings=$initialMarketListings, liquidityTier=$liquidityTier, make=$make, metadata=$metadata, model=$model, purchasePrice=$purchasePrice, year=$year]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.assetBehavior != null) {
      json[r'asset_behavior'] = this.assetBehavior;
    } else {
      json[r'asset_behavior'] = null;
    }
    json[r'asset_class'] = this.assetClass;
    if (this.initialMarketListings != null) {
      json[r'initial_market_listings'] = this.initialMarketListings;
    } else {
      json[r'initial_market_listings'] = null;
    }
    if (this.liquidityTier != null) {
      json[r'liquidity_tier'] = this.liquidityTier;
    } else {
      json[r'liquidity_tier'] = null;
    }
    if (this.make != null) {
      json[r'make'] = this.make;
    } else {
      json[r'make'] = null;
    }
    if (this.metadata != null) {
      json[r'metadata'] = this.metadata;
    } else {
      json[r'metadata'] = null;
    }
    if (this.model != null) {
      json[r'model'] = this.model;
    } else {
      json[r'model'] = null;
    }
    if (this.purchasePrice != null) {
      json[r'purchase_price'] = this.purchasePrice;
    } else {
      json[r'purchase_price'] = null;
    }
    if (this.year != null) {
      json[r'year'] = this.year;
    } else {
      json[r'year'] = null;
    }
    return json;
  }

  /// Returns a new [CreateAssetRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateAssetRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateAssetRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateAssetRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateAssetRequest(
        assetBehavior: mapValueOfType<String>(json, r'asset_behavior'),
        assetClass: mapValueOfType<String>(json, r'asset_class')!,
        initialMarketListings:
            MarketListingDto.listFromJson(json[r'initial_market_listings']),
        liquidityTier: mapValueOfType<String>(json, r'liquidity_tier'),
        make: mapValueOfType<String>(json, r'make'),
        metadata: mapValueOfType<Object>(json, r'metadata'),
        model: mapValueOfType<String>(json, r'model'),
        purchasePrice: mapValueOfType<String>(json, r'purchase_price'),
        year: mapValueOfType<int>(json, r'year'),
      );
    }
    return null;
  }

  static List<CreateAssetRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateAssetRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateAssetRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateAssetRequest> mapFromJson(dynamic json) {
    final map = <String, CreateAssetRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateAssetRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateAssetRequest-objects as value to a dart map
  static Map<String, List<CreateAssetRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateAssetRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateAssetRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'asset_class',
  };
}
