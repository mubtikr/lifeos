//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FinanceSummaryDto {
  /// Returns a new [FinanceSummaryDto] instance.
  FinanceSummaryDto({
    this.balancesByCurrency = const [],
    required this.billsDueCount,
    this.bucketTotals = const [],
    required this.currency,
    required this.month,
    required this.pendingTriageCount,
    required this.runway,
    required this.totalBalance,
  });

  /// Balances summed per currency across every account.
  List<CurrencyBalanceDto> balancesByCurrency;

  /// Active recurring bills due inside the reference month.
  int billsDueCount;

  /// Canonical five spending buckets (always present).
  List<BucketTotalDto> bucketTotals;

  /// Summary currency.
  String currency;

  /// Month block.
  MonthSummaryDto month;

  /// Transactions awaiting triage confirmation.
  int pendingTriageCount;

  /// Runway block.
  RunwayDto runway;

  /// Total balance across accounts of the summary currency.
  String totalBalance;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FinanceSummaryDto &&
          _deepEquality.equals(other.balancesByCurrency, balancesByCurrency) &&
          other.billsDueCount == billsDueCount &&
          _deepEquality.equals(other.bucketTotals, bucketTotals) &&
          other.currency == currency &&
          other.month == month &&
          other.pendingTriageCount == pendingTriageCount &&
          other.runway == runway &&
          other.totalBalance == totalBalance;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (balancesByCurrency.hashCode) +
      (billsDueCount.hashCode) +
      (bucketTotals.hashCode) +
      (currency.hashCode) +
      (month.hashCode) +
      (pendingTriageCount.hashCode) +
      (runway.hashCode) +
      (totalBalance.hashCode);

  @override
  String toString() =>
      'FinanceSummaryDto[balancesByCurrency=$balancesByCurrency, billsDueCount=$billsDueCount, bucketTotals=$bucketTotals, currency=$currency, month=$month, pendingTriageCount=$pendingTriageCount, runway=$runway, totalBalance=$totalBalance]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'balances_by_currency'] = this.balancesByCurrency;
    json[r'bills_due_count'] = this.billsDueCount;
    json[r'bucket_totals'] = this.bucketTotals;
    json[r'currency'] = this.currency;
    json[r'month'] = this.month;
    json[r'pending_triage_count'] = this.pendingTriageCount;
    json[r'runway'] = this.runway;
    json[r'total_balance'] = this.totalBalance;
    return json;
  }

  /// Returns a new [FinanceSummaryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FinanceSummaryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FinanceSummaryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FinanceSummaryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FinanceSummaryDto(
        balancesByCurrency:
            CurrencyBalanceDto.listFromJson(json[r'balances_by_currency']),
        billsDueCount: mapValueOfType<int>(json, r'bills_due_count')!,
        bucketTotals: BucketTotalDto.listFromJson(json[r'bucket_totals']),
        currency: mapValueOfType<String>(json, r'currency')!,
        month: MonthSummaryDto.fromJson(json[r'month'])!,
        pendingTriageCount: mapValueOfType<int>(json, r'pending_triage_count')!,
        runway: RunwayDto.fromJson(json[r'runway'])!,
        totalBalance: mapValueOfType<String>(json, r'total_balance')!,
      );
    }
    return null;
  }

  static List<FinanceSummaryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FinanceSummaryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FinanceSummaryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FinanceSummaryDto> mapFromJson(dynamic json) {
    final map = <String, FinanceSummaryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FinanceSummaryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FinanceSummaryDto-objects as value to a dart map
  static Map<String, List<FinanceSummaryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FinanceSummaryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FinanceSummaryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'balances_by_currency',
    'bills_due_count',
    'bucket_totals',
    'currency',
    'month',
    'pending_triage_count',
    'runway',
    'total_balance',
  };
}
