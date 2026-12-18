//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardrailEvaluateRequest {
  /// Returns a new [GuardrailEvaluateRequest] instance.
  GuardrailEvaluateRequest({
    this.currentResaleValue,
    this.emergencyMonths,
    required this.liquidCash,
    this.maxMonthlyTcoBurdenPct,
    this.maxSingleDepreciatingSharePct,
    required this.monthlyEssentialExpenses,
    required this.monthlyIncome,
    this.monthlySavings,
    required this.netWorth,
    required this.newMonthlyOperatingCost,
    required this.targetPrice,
    this.transferBufferPct,
  });

  /// Current asset resale value.
  String? currentResaleValue;

  /// Emergency cash floor months (default 6).
  ///
  /// Minimum value: 0
  int? emergencyMonths;

  /// Liquid cash in EGP.
  String liquidCash;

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

  /// Total net worth in EGP.
  String netWorth;

  /// Estimated new monthly operating cost.
  String newMonthlyOperatingCost;

  /// Target median price.
  String targetPrice;

  /// Registration/transfer buffer % (default 6).
  String? transferBufferPct;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuardrailEvaluateRequest &&
          other.currentResaleValue == currentResaleValue &&
          other.emergencyMonths == emergencyMonths &&
          other.liquidCash == liquidCash &&
          other.maxMonthlyTcoBurdenPct == maxMonthlyTcoBurdenPct &&
          other.maxSingleDepreciatingSharePct ==
              maxSingleDepreciatingSharePct &&
          other.monthlyEssentialExpenses == monthlyEssentialExpenses &&
          other.monthlyIncome == monthlyIncome &&
          other.monthlySavings == monthlySavings &&
          other.netWorth == netWorth &&
          other.newMonthlyOperatingCost == newMonthlyOperatingCost &&
          other.targetPrice == targetPrice &&
          other.transferBufferPct == transferBufferPct;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (currentResaleValue == null ? 0 : currentResaleValue!.hashCode) +
      (emergencyMonths == null ? 0 : emergencyMonths!.hashCode) +
      (liquidCash.hashCode) +
      (maxMonthlyTcoBurdenPct == null ? 0 : maxMonthlyTcoBurdenPct!.hashCode) +
      (maxSingleDepreciatingSharePct == null
          ? 0
          : maxSingleDepreciatingSharePct!.hashCode) +
      (monthlyEssentialExpenses.hashCode) +
      (monthlyIncome.hashCode) +
      (monthlySavings == null ? 0 : monthlySavings!.hashCode) +
      (netWorth.hashCode) +
      (newMonthlyOperatingCost.hashCode) +
      (targetPrice.hashCode) +
      (transferBufferPct == null ? 0 : transferBufferPct!.hashCode);

  @override
  String toString() =>
      'GuardrailEvaluateRequest[currentResaleValue=$currentResaleValue, emergencyMonths=$emergencyMonths, liquidCash=$liquidCash, maxMonthlyTcoBurdenPct=$maxMonthlyTcoBurdenPct, maxSingleDepreciatingSharePct=$maxSingleDepreciatingSharePct, monthlyEssentialExpenses=$monthlyEssentialExpenses, monthlyIncome=$monthlyIncome, monthlySavings=$monthlySavings, netWorth=$netWorth, newMonthlyOperatingCost=$newMonthlyOperatingCost, targetPrice=$targetPrice, transferBufferPct=$transferBufferPct]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.currentResaleValue != null) {
      json[r'current_resale_value'] = this.currentResaleValue;
    } else {
      json[r'current_resale_value'] = null;
    }
    if (this.emergencyMonths != null) {
      json[r'emergency_months'] = this.emergencyMonths;
    } else {
      json[r'emergency_months'] = null;
    }
    json[r'liquid_cash'] = this.liquidCash;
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
    json[r'net_worth'] = this.netWorth;
    json[r'new_monthly_operating_cost'] = this.newMonthlyOperatingCost;
    json[r'target_price'] = this.targetPrice;
    if (this.transferBufferPct != null) {
      json[r'transfer_buffer_pct'] = this.transferBufferPct;
    } else {
      json[r'transfer_buffer_pct'] = null;
    }
    return json;
  }

  /// Returns a new [GuardrailEvaluateRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuardrailEvaluateRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "GuardrailEvaluateRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "GuardrailEvaluateRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return GuardrailEvaluateRequest(
        currentResaleValue:
            mapValueOfType<String>(json, r'current_resale_value'),
        emergencyMonths: mapValueOfType<int>(json, r'emergency_months'),
        liquidCash: mapValueOfType<String>(json, r'liquid_cash')!,
        maxMonthlyTcoBurdenPct:
            mapValueOfType<String>(json, r'max_monthly_tco_burden_pct'),
        maxSingleDepreciatingSharePct:
            mapValueOfType<String>(json, r'max_single_depreciating_share_pct'),
        monthlyEssentialExpenses:
            mapValueOfType<String>(json, r'monthly_essential_expenses')!,
        monthlyIncome: mapValueOfType<String>(json, r'monthly_income')!,
        monthlySavings: mapValueOfType<String>(json, r'monthly_savings'),
        netWorth: mapValueOfType<String>(json, r'net_worth')!,
        newMonthlyOperatingCost:
            mapValueOfType<String>(json, r'new_monthly_operating_cost')!,
        targetPrice: mapValueOfType<String>(json, r'target_price')!,
        transferBufferPct: mapValueOfType<String>(json, r'transfer_buffer_pct'),
      );
    }
    return null;
  }

  static List<GuardrailEvaluateRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuardrailEvaluateRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuardrailEvaluateRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuardrailEvaluateRequest> mapFromJson(dynamic json) {
    final map = <String, GuardrailEvaluateRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuardrailEvaluateRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuardrailEvaluateRequest-objects as value to a dart map
  static Map<String, List<GuardrailEvaluateRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuardrailEvaluateRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuardrailEvaluateRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'liquid_cash',
    'monthly_essential_expenses',
    'monthly_income',
    'net_worth',
    'new_monthly_operating_cost',
    'target_price',
  };
}
