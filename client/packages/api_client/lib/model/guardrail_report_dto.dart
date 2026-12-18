//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardrailReportDto {
  /// Returns a new [GuardrailReportDto] instance.
  GuardrailReportDto({
    required this.assetCapOk,
    required this.cashFloorOk,
    required this.emergencyCashFloor,
    required this.incomeBurdenOk,
    required this.incomeBurdenPct,
    required this.maxSingleAssetValue,
    this.monthsToSafeToBuy,
    required this.postPurchaseLiquidCash,
    this.reasons = const [],
    this.safeToBuyDate,
    required this.safeToBuyLiquidCash,
    required this.safeToBuyMonthlyIncome,
    required this.safeToBuyNetWorth,
    required this.singleAssetSharePct,
    required this.tradeInGap,
    required this.verdict,
  });

  /// Net-worth cap check.
  bool assetCapOk;

  /// Emergency cash floor check.
  bool cashFloorOk;

  /// 6-month emergency cash floor.
  String emergencyCashFloor;

  /// Monthly TCO income burden check.
  bool incomeBurdenOk;

  /// Monthly TCO as % of income.
  String incomeBurdenPct;

  /// Max single depreciating asset value allowed.
  String maxSingleAssetValue;

  /// Projected months until safe-to-buy.
  ///
  /// Minimum value: 0
  int? monthsToSafeToBuy;

  /// Liquid cash after the purchase gap.
  String postPurchaseLiquidCash;

  /// Machine-readable breach reason codes.
  List<String> reasons;

  /// ISO date when safe-to-buy is reached.
  String? safeToBuyDate;

  /// Liquid cash required to be READY.
  String safeToBuyLiquidCash;

  /// Monthly income required to be READY.
  String safeToBuyMonthlyIncome;

  /// Net worth required to be READY.
  String safeToBuyNetWorth;

  /// Target as a share of net worth.
  String singleAssetSharePct;

  /// Trade-in swap gap breakdown.
  TradeInGapDto tradeInGap;

  /// `READY` or `BLOCKED_OVEREXTENDED`.
  String verdict;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuardrailReportDto &&
          other.assetCapOk == assetCapOk &&
          other.cashFloorOk == cashFloorOk &&
          other.emergencyCashFloor == emergencyCashFloor &&
          other.incomeBurdenOk == incomeBurdenOk &&
          other.incomeBurdenPct == incomeBurdenPct &&
          other.maxSingleAssetValue == maxSingleAssetValue &&
          other.monthsToSafeToBuy == monthsToSafeToBuy &&
          other.postPurchaseLiquidCash == postPurchaseLiquidCash &&
          _deepEquality.equals(other.reasons, reasons) &&
          other.safeToBuyDate == safeToBuyDate &&
          other.safeToBuyLiquidCash == safeToBuyLiquidCash &&
          other.safeToBuyMonthlyIncome == safeToBuyMonthlyIncome &&
          other.safeToBuyNetWorth == safeToBuyNetWorth &&
          other.singleAssetSharePct == singleAssetSharePct &&
          other.tradeInGap == tradeInGap &&
          other.verdict == verdict;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (assetCapOk.hashCode) +
      (cashFloorOk.hashCode) +
      (emergencyCashFloor.hashCode) +
      (incomeBurdenOk.hashCode) +
      (incomeBurdenPct.hashCode) +
      (maxSingleAssetValue.hashCode) +
      (monthsToSafeToBuy == null ? 0 : monthsToSafeToBuy!.hashCode) +
      (postPurchaseLiquidCash.hashCode) +
      (reasons.hashCode) +
      (safeToBuyDate == null ? 0 : safeToBuyDate!.hashCode) +
      (safeToBuyLiquidCash.hashCode) +
      (safeToBuyMonthlyIncome.hashCode) +
      (safeToBuyNetWorth.hashCode) +
      (singleAssetSharePct.hashCode) +
      (tradeInGap.hashCode) +
      (verdict.hashCode);

  @override
  String toString() =>
      'GuardrailReportDto[assetCapOk=$assetCapOk, cashFloorOk=$cashFloorOk, emergencyCashFloor=$emergencyCashFloor, incomeBurdenOk=$incomeBurdenOk, incomeBurdenPct=$incomeBurdenPct, maxSingleAssetValue=$maxSingleAssetValue, monthsToSafeToBuy=$monthsToSafeToBuy, postPurchaseLiquidCash=$postPurchaseLiquidCash, reasons=$reasons, safeToBuyDate=$safeToBuyDate, safeToBuyLiquidCash=$safeToBuyLiquidCash, safeToBuyMonthlyIncome=$safeToBuyMonthlyIncome, safeToBuyNetWorth=$safeToBuyNetWorth, singleAssetSharePct=$singleAssetSharePct, tradeInGap=$tradeInGap, verdict=$verdict]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'asset_cap_ok'] = this.assetCapOk;
    json[r'cash_floor_ok'] = this.cashFloorOk;
    json[r'emergency_cash_floor'] = this.emergencyCashFloor;
    json[r'income_burden_ok'] = this.incomeBurdenOk;
    json[r'income_burden_pct'] = this.incomeBurdenPct;
    json[r'max_single_asset_value'] = this.maxSingleAssetValue;
    if (this.monthsToSafeToBuy != null) {
      json[r'months_to_safe_to_buy'] = this.monthsToSafeToBuy;
    } else {
      json[r'months_to_safe_to_buy'] = null;
    }
    json[r'post_purchase_liquid_cash'] = this.postPurchaseLiquidCash;
    json[r'reasons'] = this.reasons;
    if (this.safeToBuyDate != null) {
      json[r'safe_to_buy_date'] = this.safeToBuyDate;
    } else {
      json[r'safe_to_buy_date'] = null;
    }
    json[r'safe_to_buy_liquid_cash'] = this.safeToBuyLiquidCash;
    json[r'safe_to_buy_monthly_income'] = this.safeToBuyMonthlyIncome;
    json[r'safe_to_buy_net_worth'] = this.safeToBuyNetWorth;
    json[r'single_asset_share_pct'] = this.singleAssetSharePct;
    json[r'trade_in_gap'] = this.tradeInGap;
    json[r'verdict'] = this.verdict;
    return json;
  }

  /// Returns a new [GuardrailReportDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuardrailReportDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "GuardrailReportDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "GuardrailReportDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return GuardrailReportDto(
        assetCapOk: mapValueOfType<bool>(json, r'asset_cap_ok')!,
        cashFloorOk: mapValueOfType<bool>(json, r'cash_floor_ok')!,
        emergencyCashFloor:
            mapValueOfType<String>(json, r'emergency_cash_floor')!,
        incomeBurdenOk: mapValueOfType<bool>(json, r'income_burden_ok')!,
        incomeBurdenPct: mapValueOfType<String>(json, r'income_burden_pct')!,
        maxSingleAssetValue:
            mapValueOfType<String>(json, r'max_single_asset_value')!,
        monthsToSafeToBuy: mapValueOfType<int>(json, r'months_to_safe_to_buy'),
        postPurchaseLiquidCash:
            mapValueOfType<String>(json, r'post_purchase_liquid_cash')!,
        reasons: json[r'reasons'] is Iterable
            ? (json[r'reasons'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        safeToBuyDate: mapValueOfType<String>(json, r'safe_to_buy_date'),
        safeToBuyLiquidCash:
            mapValueOfType<String>(json, r'safe_to_buy_liquid_cash')!,
        safeToBuyMonthlyIncome:
            mapValueOfType<String>(json, r'safe_to_buy_monthly_income')!,
        safeToBuyNetWorth:
            mapValueOfType<String>(json, r'safe_to_buy_net_worth')!,
        singleAssetSharePct:
            mapValueOfType<String>(json, r'single_asset_share_pct')!,
        tradeInGap: TradeInGapDto.fromJson(json[r'trade_in_gap'])!,
        verdict: mapValueOfType<String>(json, r'verdict')!,
      );
    }
    return null;
  }

  static List<GuardrailReportDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuardrailReportDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuardrailReportDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuardrailReportDto> mapFromJson(dynamic json) {
    final map = <String, GuardrailReportDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuardrailReportDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuardrailReportDto-objects as value to a dart map
  static Map<String, List<GuardrailReportDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuardrailReportDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuardrailReportDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'asset_cap_ok',
    'cash_floor_ok',
    'emergency_cash_floor',
    'income_burden_ok',
    'income_burden_pct',
    'max_single_asset_value',
    'post_purchase_liquid_cash',
    'reasons',
    'safe_to_buy_liquid_cash',
    'safe_to_buy_monthly_income',
    'safe_to_buy_net_worth',
    'single_asset_share_pct',
    'trade_in_gap',
    'verdict',
  };
}
