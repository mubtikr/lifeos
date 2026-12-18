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
    required this.accountName,
    required this.amount,
    this.counterparty,
    required this.createdAt,
    required this.currency,
    required this.direction,
    this.egpEquivalent,
    required this.id,
    required this.impulseFlag,
    this.intentBucket,
    this.merchant,
    this.note,
    this.primaryCategoryId,
    required this.source_,
    this.transferPairId,
    required this.triageStatus,
    required this.updatedAt,
  });

  /// Owning account.
  String accountId;

  /// Owning account display name.
  String accountName;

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

  /// Late-night discretionary impulse flag.
  bool impulseFlag;

  /// Intent bucket wire value when known.
  String? intentBucket;

  /// Merchant display name.
  String? merchant;

  /// Free-form user note.
  String? note;

  /// Primary life category when assigned.
  String? primaryCategoryId;

  /// capture | manual | adjustment | transfer | recurring.
  String source_;

  /// Linked transfer leg when this row is part of an internal transfer.
  String? transferPairId;

  /// `auto`, `pending_review` or `confirmed`.
  String triageStatus;

  /// RFC 3339 last-update timestamp.
  String updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionDto &&
          other.accountId == accountId &&
          other.accountName == accountName &&
          other.amount == amount &&
          other.counterparty == counterparty &&
          other.createdAt == createdAt &&
          other.currency == currency &&
          other.direction == direction &&
          other.egpEquivalent == egpEquivalent &&
          other.id == id &&
          other.impulseFlag == impulseFlag &&
          other.intentBucket == intentBucket &&
          other.merchant == merchant &&
          other.note == note &&
          other.primaryCategoryId == primaryCategoryId &&
          other.source_ == source_ &&
          other.transferPairId == transferPairId &&
          other.triageStatus == triageStatus &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId.hashCode) +
      (accountName.hashCode) +
      (amount.hashCode) +
      (counterparty == null ? 0 : counterparty!.hashCode) +
      (createdAt.hashCode) +
      (currency.hashCode) +
      (direction.hashCode) +
      (egpEquivalent == null ? 0 : egpEquivalent!.hashCode) +
      (id.hashCode) +
      (impulseFlag.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (merchant == null ? 0 : merchant!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (source_.hashCode) +
      (transferPairId == null ? 0 : transferPairId!.hashCode) +
      (triageStatus.hashCode) +
      (updatedAt.hashCode);

  @override
  String toString() =>
      'TransactionDto[accountId=$accountId, accountName=$accountName, amount=$amount, counterparty=$counterparty, createdAt=$createdAt, currency=$currency, direction=$direction, egpEquivalent=$egpEquivalent, id=$id, impulseFlag=$impulseFlag, intentBucket=$intentBucket, merchant=$merchant, note=$note, primaryCategoryId=$primaryCategoryId, source_=$source_, transferPairId=$transferPairId, triageStatus=$triageStatus, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'account_id'] = this.accountId;
    json[r'account_name'] = this.accountName;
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
    json[r'impulse_flag'] = this.impulseFlag;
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
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    json[r'source'] = this.source_;
    if (this.transferPairId != null) {
      json[r'transfer_pair_id'] = this.transferPairId;
    } else {
      json[r'transfer_pair_id'] = null;
    }
    json[r'triage_status'] = this.triageStatus;
    json[r'updated_at'] = this.updatedAt;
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
        accountName: mapValueOfType<String>(json, r'account_name')!,
        amount: mapValueOfType<String>(json, r'amount')!,
        counterparty: mapValueOfType<String>(json, r'counterparty'),
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        direction: mapValueOfType<String>(json, r'direction')!,
        egpEquivalent: mapValueOfType<String>(json, r'egp_equivalent'),
        id: mapValueOfType<String>(json, r'id')!,
        impulseFlag: mapValueOfType<bool>(json, r'impulse_flag')!,
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        merchant: mapValueOfType<String>(json, r'merchant'),
        note: mapValueOfType<String>(json, r'note'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        source_: mapValueOfType<String>(json, r'source')!,
        transferPairId: mapValueOfType<String>(json, r'transfer_pair_id'),
        triageStatus: mapValueOfType<String>(json, r'triage_status')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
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
    'account_name',
    'amount',
    'created_at',
    'currency',
    'direction',
    'id',
    'impulse_flag',
    'source',
    'triage_status',
    'updated_at',
  };
}
