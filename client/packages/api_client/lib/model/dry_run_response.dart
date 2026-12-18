//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DryRunResponse {
  /// Returns a new [DryRunResponse] instance.
  DryRunResponse({
    required this.accountConfidence,
    this.accountId,
    this.accountName,
    required this.amount,
    this.counterparty,
    required this.currency,
    required this.direction,
    this.institution,
    this.intentBucket,
    this.merchant,
    this.parseErrors = const [],
    required this.triageStatus,
  });

  /// `high`, `medium` or `none`.
  String accountConfidence;

  /// Guessed account id.
  String? accountId;

  /// Guessed account name.
  String? accountName;

  /// Parsed decimal amount.
  String amount;

  /// Parsed counterparty.
  String? counterparty;

  /// Parsed ISO-4217 code.
  String currency;

  /// Parsed direction.
  String direction;

  /// Matched institution when known.
  String? institution;

  /// Parsed/classified intent bucket.
  String? intentBucket;

  /// Parsed merchant.
  String? merchant;

  /// Non-fatal parse diagnostics.
  List<String> parseErrors;

  /// Effective triage status.
  String triageStatus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DryRunResponse &&
          other.accountConfidence == accountConfidence &&
          other.accountId == accountId &&
          other.accountName == accountName &&
          other.amount == amount &&
          other.counterparty == counterparty &&
          other.currency == currency &&
          other.direction == direction &&
          other.institution == institution &&
          other.intentBucket == intentBucket &&
          other.merchant == merchant &&
          _deepEquality.equals(other.parseErrors, parseErrors) &&
          other.triageStatus == triageStatus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountConfidence.hashCode) +
      (accountId == null ? 0 : accountId!.hashCode) +
      (accountName == null ? 0 : accountName!.hashCode) +
      (amount.hashCode) +
      (counterparty == null ? 0 : counterparty!.hashCode) +
      (currency.hashCode) +
      (direction.hashCode) +
      (institution == null ? 0 : institution!.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (merchant == null ? 0 : merchant!.hashCode) +
      (parseErrors.hashCode) +
      (triageStatus.hashCode);

  @override
  String toString() =>
      'DryRunResponse[accountConfidence=$accountConfidence, accountId=$accountId, accountName=$accountName, amount=$amount, counterparty=$counterparty, currency=$currency, direction=$direction, institution=$institution, intentBucket=$intentBucket, merchant=$merchant, parseErrors=$parseErrors, triageStatus=$triageStatus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'account_confidence'] = this.accountConfidence;
    if (this.accountId != null) {
      json[r'account_id'] = this.accountId;
    } else {
      json[r'account_id'] = null;
    }
    if (this.accountName != null) {
      json[r'account_name'] = this.accountName;
    } else {
      json[r'account_name'] = null;
    }
    json[r'amount'] = this.amount;
    if (this.counterparty != null) {
      json[r'counterparty'] = this.counterparty;
    } else {
      json[r'counterparty'] = null;
    }
    json[r'currency'] = this.currency;
    json[r'direction'] = this.direction;
    if (this.institution != null) {
      json[r'institution'] = this.institution;
    } else {
      json[r'institution'] = null;
    }
    if (this.intentBucket != null) {
      json[r'intent_bucket'] = this.intentBucket;
    } else {
      json[r'intent_bucket'] = null;
    }
    if (this.merchant != null) {
      json[r'merchant'] = this.merchant;
    } else {
      json[r'merchant'] = null;
    }
    json[r'parse_errors'] = this.parseErrors;
    json[r'triage_status'] = this.triageStatus;
    return json;
  }

  /// Returns a new [DryRunResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DryRunResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DryRunResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DryRunResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DryRunResponse(
        accountConfidence: mapValueOfType<String>(json, r'account_confidence')!,
        accountId: mapValueOfType<String>(json, r'account_id'),
        accountName: mapValueOfType<String>(json, r'account_name'),
        amount: mapValueOfType<String>(json, r'amount')!,
        counterparty: mapValueOfType<String>(json, r'counterparty'),
        currency: mapValueOfType<String>(json, r'currency')!,
        direction: mapValueOfType<String>(json, r'direction')!,
        institution: mapValueOfType<String>(json, r'institution'),
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        merchant: mapValueOfType<String>(json, r'merchant'),
        parseErrors: json[r'parse_errors'] is Iterable
            ? (json[r'parse_errors'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        triageStatus: mapValueOfType<String>(json, r'triage_status')!,
      );
    }
    return null;
  }

  static List<DryRunResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DryRunResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DryRunResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DryRunResponse> mapFromJson(dynamic json) {
    final map = <String, DryRunResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DryRunResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DryRunResponse-objects as value to a dart map
  static Map<String, List<DryRunResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DryRunResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DryRunResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'account_confidence',
    'amount',
    'currency',
    'direction',
    'parse_errors',
    'triage_status',
  };
}
