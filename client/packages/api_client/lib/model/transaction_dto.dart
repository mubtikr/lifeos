//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TransactionDto {
  /// Returns a new [TransactionDto] instance.
  TransactionDto({
    required this.accountId,
    required this.amount,
    this.counterparty,
    required this.createdAt,
    required this.currency,
    required this.direction,
    this.egpEquivalent,
    required this.id,
    this.intentBucket,
    this.merchant,
    this.transferPairId,
    required this.triageStatus,
  });

  /// Owning account.
  String accountId;

  /// Decimal string.
  String amount;

  /// InstaPay handle or wallet phone number.
  String? counterparty;

  /// RFC 3339 capture timestamp.
  String createdAt;

  /// ISO-4217 code.
  String currency;

  /// `debit` or `credit`.
  String direction;

  /// Exact EGP equivalent when an explicit FX rate was supplied.
  String? egpEquivalent;

  /// Primary key.
  String id;

  /// Intent bucket wire value when known.
  String? intentBucket;

  /// Merchant display name.
  String? merchant;

  /// Linked transfer leg when this row is part of an internal transfer.
  String? transferPairId;

  /// `auto`, `pending_review` or `confirmed`.
  String triageStatus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionDto &&
          other.accountId == accountId &&
          other.amount == amount &&
          other.counterparty == counterparty &&
          other.createdAt == createdAt &&
          other.currency == currency &&
          other.direction == direction &&
          other.egpEquivalent == egpEquivalent &&
          other.id == id &&
          other.intentBucket == intentBucket &&
          other.merchant == merchant &&
          other.transferPairId == transferPairId &&
          other.triageStatus == triageStatus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId.hashCode) +
      (amount.hashCode) +
      (counterparty == null ? 0 : counterparty!.hashCode) +
      (createdAt.hashCode) +
      (currency.hashCode) +
      (direction.hashCode) +
      (egpEquivalent == null ? 0 : egpEquivalent!.hashCode) +
      (id.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (merchant == null ? 0 : merchant!.hashCode) +
      (transferPairId == null ? 0 : transferPairId!.hashCode) +
      (triageStatus.hashCode);

  @override
  String toString() =>
      'TransactionDto[accountId=$accountId, amount=$amount, counterparty=$counterparty, createdAt=$createdAt, currency=$currency, direction=$direction, egpEquivalent=$egpEquivalent, id=$id, intentBucket=$intentBucket, merchant=$merchant, transferPairId=$transferPairId, triageStatus=$triageStatus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'account_id'] = this.accountId;
    json[r'amount'] = this.amount;
    if (this.counterparty != null) {
      json[r'counterparty'] = this.counterparty;
    } else {
      json[r'counterparty'] = null;
    }
    json[r'created_at'] = this.createdAt;
    json[r'currency'] = this.currency;
    json[r'direction'] = this.direction;
    if (this.egpEquivalent != null) {
      json[r'egp_equivalent'] = this.egpEquivalent;
    } else {
      json[r'egp_equivalent'] = null;
    }
    json[r'id'] = this.id;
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
    if (this.transferPairId != null) {
      json[r'transfer_pair_id'] = this.transferPairId;
    } else {
      json[r'transfer_pair_id'] = null;
    }
    json[r'triage_status'] = this.triageStatus;
    return json;
  }

  /// Returns a new [TransactionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TransactionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TransactionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TransactionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TransactionDto(
        accountId: mapValueOfType<String>(json, r'account_id')!,
        amount: mapValueOfType<String>(json, r'amount')!,
        counterparty: mapValueOfType<String>(json, r'counterparty'),
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        direction: mapValueOfType<String>(json, r'direction')!,
        egpEquivalent: mapValueOfType<String>(json, r'egp_equivalent'),
        id: mapValueOfType<String>(json, r'id')!,
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        merchant: mapValueOfType<String>(json, r'merchant'),
        transferPairId: mapValueOfType<String>(json, r'transfer_pair_id'),
        triageStatus: mapValueOfType<String>(json, r'triage_status')!,
      );
    }
    return null;
  }

  static List<TransactionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TransactionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TransactionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TransactionDto> mapFromJson(dynamic json) {
    final map = <String, TransactionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TransactionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TransactionDto-objects as value to a dart map
  static Map<String, List<TransactionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TransactionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TransactionDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'account_id',
    'amount',
    'created_at',
    'currency',
    'direction',
    'id',
    'triage_status',
  };
}
