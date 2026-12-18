//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AcquisitionRoiStructuredDto {
  /// Returns a new [AcquisitionRoiStructuredDto] instance.
  AcquisitionRoiStructuredDto({
    this.budgetCurrency,
    this.budgetOk,
    this.budgetRemaining,
    this.freeUrl,
    this.paidPrice,
    this.paidUrl,
    this.recommendationId,
    this.skippedTiers = const [],
    this.tierResolved,
  });

  /// ISO-4217 currency of the budget snapshot.
  String? budgetCurrency;

  /// Whether the learning budget allows the paid option.
  bool? budgetOk;

  /// Decimal string remaining budget.
  String? budgetRemaining;

  /// Free option URL.
  String? freeUrl;

  /// Exact paid option price label.
  String? paidPrice;

  /// Best-value paid option URL.
  String? paidUrl;

  /// Persisted acquisition recommendation id, when one exists.
  String? recommendationId;

  /// Tiers bypassed or evaluated empty along the waterfall.
  List<String> skippedTiers;

  /// Tier that resolved the waterfall (`owned`, `subscription`, `web`, `paid`).
  String? tierResolved;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcquisitionRoiStructuredDto &&
          other.budgetCurrency == budgetCurrency &&
          other.budgetOk == budgetOk &&
          other.budgetRemaining == budgetRemaining &&
          other.freeUrl == freeUrl &&
          other.paidPrice == paidPrice &&
          other.paidUrl == paidUrl &&
          other.recommendationId == recommendationId &&
          _deepEquality.equals(other.skippedTiers, skippedTiers) &&
          other.tierResolved == tierResolved;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (budgetCurrency == null ? 0 : budgetCurrency!.hashCode) +
      (budgetOk == null ? 0 : budgetOk!.hashCode) +
      (budgetRemaining == null ? 0 : budgetRemaining!.hashCode) +
      (freeUrl == null ? 0 : freeUrl!.hashCode) +
      (paidPrice == null ? 0 : paidPrice!.hashCode) +
      (paidUrl == null ? 0 : paidUrl!.hashCode) +
      (recommendationId == null ? 0 : recommendationId!.hashCode) +
      (skippedTiers.hashCode) +
      (tierResolved == null ? 0 : tierResolved!.hashCode);

  @override
  String toString() =>
      'AcquisitionRoiStructuredDto[budgetCurrency=$budgetCurrency, budgetOk=$budgetOk, budgetRemaining=$budgetRemaining, freeUrl=$freeUrl, paidPrice=$paidPrice, paidUrl=$paidUrl, recommendationId=$recommendationId, skippedTiers=$skippedTiers, tierResolved=$tierResolved]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.budgetCurrency != null) {
      json[r'budget_currency'] = this.budgetCurrency;
    } else {
      json[r'budget_currency'] = null;
    }
    if (this.budgetOk != null) {
      json[r'budget_ok'] = this.budgetOk;
    } else {
      json[r'budget_ok'] = null;
    }
    if (this.budgetRemaining != null) {
      json[r'budget_remaining'] = this.budgetRemaining;
    } else {
      json[r'budget_remaining'] = null;
    }
    if (this.freeUrl != null) {
      json[r'free_url'] = this.freeUrl;
    } else {
      json[r'free_url'] = null;
    }
    if (this.paidPrice != null) {
      json[r'paid_price'] = this.paidPrice;
    } else {
      json[r'paid_price'] = null;
    }
    if (this.paidUrl != null) {
      json[r'paid_url'] = this.paidUrl;
    } else {
      json[r'paid_url'] = null;
    }
    if (this.recommendationId != null) {
      json[r'recommendation_id'] = this.recommendationId;
    } else {
      json[r'recommendation_id'] = null;
    }
    json[r'skipped_tiers'] = this.skippedTiers;
    if (this.tierResolved != null) {
      json[r'tier_resolved'] = this.tierResolved;
    } else {
      json[r'tier_resolved'] = null;
    }
    return json;
  }

  /// Returns a new [AcquisitionRoiStructuredDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AcquisitionRoiStructuredDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AcquisitionRoiStructuredDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AcquisitionRoiStructuredDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AcquisitionRoiStructuredDto(
        budgetCurrency: mapValueOfType<String>(json, r'budget_currency'),
        budgetOk: mapValueOfType<bool>(json, r'budget_ok'),
        budgetRemaining: mapValueOfType<String>(json, r'budget_remaining'),
        freeUrl: mapValueOfType<String>(json, r'free_url'),
        paidPrice: mapValueOfType<String>(json, r'paid_price'),
        paidUrl: mapValueOfType<String>(json, r'paid_url'),
        recommendationId: mapValueOfType<String>(json, r'recommendation_id'),
        skippedTiers: json[r'skipped_tiers'] is Iterable
            ? (json[r'skipped_tiers'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        tierResolved: mapValueOfType<String>(json, r'tier_resolved'),
      );
    }
    return null;
  }

  static List<AcquisitionRoiStructuredDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AcquisitionRoiStructuredDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AcquisitionRoiStructuredDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AcquisitionRoiStructuredDto> mapFromJson(dynamic json) {
    final map = <String, AcquisitionRoiStructuredDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AcquisitionRoiStructuredDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AcquisitionRoiStructuredDto-objects as value to a dart map
  static Map<String, List<AcquisitionRoiStructuredDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AcquisitionRoiStructuredDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AcquisitionRoiStructuredDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'skipped_tiers',
  };
}
