//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateAssetGoalRequest {
  /// Returns a new [CreateAssetGoalRequest] instance.
  CreateAssetGoalRequest({
    this.emergencyMonths,
    this.maxMonthlyTcoBurdenPct,
    this.maxSingleDepreciatingSharePct,
    required this.monthlyEssentialExpenses,
    required this.monthlyIncome,
    this.monthlySavings,
    required this.newMonthlyOperatingCost,
    required this.targetMedianPrice,
    required this.targetTitle,
    this.tradeInAssetId,
    this.transferBufferPct,
  });

  /// Emergency cash floor months (default 6).
  ///
  /// Minimum value: 0
  int? emergencyMonths;

  /// Max monthly TCO burden % (default 15).
  String? maxMonthlyTcoBurdenPct;

  /// Max single depreciating asset share % (default 30).
  String? maxSingleDepreciatingSharePct;

  /// Monthly essential living expenses.
  String monthlyEssentialExpenses;

  /// Reliable monthly income.
  String monthlyIncome;

  /// Optional monthly savings for safe-to-buy projection.
  String? monthlySavings;

  /// Estimated new monthly operating cost.
  String newMonthlyOperatingCost;

  /// Target median price.
  String targetMedianPrice;

  /// Goal title.
  String targetTitle;

  /// Existing asset to trade in.
  String? tradeInAssetId;

  /// Registration/transfer buffer % (default 6).
  String? transferBufferPct;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateAssetGoalRequest &&
          other.emergencyMonths == emergencyMonths &&
          other.maxMonthlyTcoBurdenPct == maxMonthlyTcoBurdenPct &&
          other.maxSingleDepreciatingSharePct ==
              maxSingleDepreciatingSharePct &&
          other.monthlyEssentialExpenses == monthlyEssentialExpenses &&
          other.monthlyIncome == monthlyIncome &&
          other.monthlySavings == monthlySavings &&
          other.newMonthlyOperatingCost == newMonthlyOperatingCost &&
          other.targetMedianPrice == targetMedianPrice &&
          other.targetTitle == targetTitle &&
          other.tradeInAssetId == tradeInAssetId &&
          other.transferBufferPct == transferBufferPct;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (emergencyMonths == null ? 0 : emergencyMonths!.hashCode) +
      (maxMonthlyTcoBurdenPct == null ? 0 : maxMonthlyTcoBurdenPct!.hashCode) +
      (maxSingleDepreciatingSharePct == null
          ? 0
          : maxSingleDepreciatingSharePct!.hashCode) +
      (monthlyEssentialExpenses.hashCode) +
      (monthlyIncome.hashCode) +
      (monthlySavings == null ? 0 : monthlySavings!.hashCode) +
      (newMonthlyOperatingCost.hashCode) +
      (targetMedianPrice.hashCode) +
      (targetTitle.hashCode) +
      (tradeInAssetId == null ? 0 : tradeInAssetId!.hashCode) +
      (transferBufferPct == null ? 0 : transferBufferPct!.hashCode);

  @override
  String toString() =>
      'CreateAssetGoalRequest[emergencyMonths=$emergencyMonths, maxMonthlyTcoBurdenPct=$maxMonthlyTcoBurdenPct, maxSingleDepreciatingSharePct=$maxSingleDepreciatingSharePct, monthlyEssentialExpenses=$monthlyEssentialExpenses, monthlyIncome=$monthlyIncome, monthlySavings=$monthlySavings, newMonthlyOperatingCost=$newMonthlyOperatingCost, targetMedianPrice=$targetMedianPrice, targetTitle=$targetTitle, tradeInAssetId=$tradeInAssetId, transferBufferPct=$transferBufferPct]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.emergencyMonths != null) {
      json[r'emergency_months'] = this.emergencyMonths;
    } else {
      json[r'emergency_months'] = null;
    }
    if (this.maxMonthlyTcoBurdenPct != null) {
      json[r'max_monthly_tco_burden_pct'] = this.maxMonthlyTcoBurdenPct;
    } else {
      json[r'max_monthly_tco_burden_pct'] = null;
    }
    if (this.maxSingleDepreciatingSharePct != null) {
      json[r'max_single_depreciating_share_pct'] =
          this.maxSingleDepreciatingSharePct;
    } else {
      json[r'max_single_depreciating_share_pct'] = null;
    }
    json[r'monthly_essential_expenses'] = this.monthlyEssentialExpenses;
    json[r'monthly_income'] = this.monthlyIncome;
    if (this.monthlySavings != null) {
      json[r'monthly_savings'] = this.monthlySavings;
    } else {
      json[r'monthly_savings'] = null;
    }
    json[r'new_monthly_operating_cost'] = this.newMonthlyOperatingCost;
    json[r'target_median_price'] = this.targetMedianPrice;
    json[r'target_title'] = this.targetTitle;
    if (this.tradeInAssetId != null) {
      json[r'trade_in_asset_id'] = this.tradeInAssetId;
    } else {
      json[r'trade_in_asset_id'] = null;
    }
    if (this.transferBufferPct != null) {
      json[r'transfer_buffer_pct'] = this.transferBufferPct;
    } else {
      json[r'transfer_buffer_pct'] = null;
    }
    return json;
  }

  /// Returns a new [CreateAssetGoalRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateAssetGoalRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateAssetGoalRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateAssetGoalRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateAssetGoalRequest(
        emergencyMonths: mapValueOfType<int>(json, r'emergency_months'),
        maxMonthlyTcoBurdenPct:
            mapValueOfType<String>(json, r'max_monthly_tco_burden_pct'),
        maxSingleDepreciatingSharePct:
            mapValueOfType<String>(json, r'max_single_depreciating_share_pct'),
        monthlyEssentialExpenses:
            mapValueOfType<String>(json, r'monthly_essential_expenses')!,
        monthlyIncome: mapValueOfType<String>(json, r'monthly_income')!,
        monthlySavings: mapValueOfType<String>(json, r'monthly_savings'),
        newMonthlyOperatingCost:
            mapValueOfType<String>(json, r'new_monthly_operating_cost')!,
        targetMedianPrice:
            mapValueOfType<String>(json, r'target_median_price')!,
        targetTitle: mapValueOfType<String>(json, r'target_title')!,
        tradeInAssetId: mapValueOfType<String>(json, r'trade_in_asset_id'),
        transferBufferPct: mapValueOfType<String>(json, r'transfer_buffer_pct'),
      );
    }
    return null;
  }

  static List<CreateAssetGoalRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateAssetGoalRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateAssetGoalRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateAssetGoalRequest> mapFromJson(dynamic json) {
    final map = <String, CreateAssetGoalRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateAssetGoalRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateAssetGoalRequest-objects as value to a dart map
  static Map<String, List<CreateAssetGoalRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateAssetGoalRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateAssetGoalRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'monthly_essential_expenses',
    'monthly_income',
    'new_monthly_operating_cost',
    'target_median_price',
    'target_title',
  };
}
