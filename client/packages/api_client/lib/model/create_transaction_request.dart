//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateTransactionRequest {
  /// Returns a new [CreateTransactionRequest] instance.
  CreateTransactionRequest({
    required this.accountId,
    required this.amount,
    this.counterparty,
    required this.currency,
    required this.direction,
    this.fxRate,
    this.intentBucket,
    this.merchant,
    this.note,
    this.occurredAt,
    this.primaryCategoryId,
  });

  /// Target account.
  String accountId;

  /// Exact positive decimal string (scale <= 4).
  String amount;

  /// Counterparty handle.
  String? counterparty;

  /// ISO-4217 code.
  String currency;

  /// `debit` or `credit`.
  String direction;

  /// Optional EGP-per-unit rate for cross-currency capture.
  String? fxRate;

  /// Intent bucket wire value.
  String? intentBucket;

  /// Merchant display name.
  String? merchant;

  /// Optional free-form note (max 500 chars).
  String? note;

  /// Optional RFC 3339 occurrence timestamp.
  String? occurredAt;

  /// Optional primary life category.
  String? primaryCategoryId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateTransactionRequest &&
          other.accountId == accountId &&
          other.amount == amount &&
          other.counterparty == counterparty &&
          other.currency == currency &&
          other.direction == direction &&
          other.fxRate == fxRate &&
          other.intentBucket == intentBucket &&
          other.merchant == merchant &&
          other.note == note &&
          other.occurredAt == occurredAt &&
          other.primaryCategoryId == primaryCategoryId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId.hashCode) +
      (amount.hashCode) +
      (counterparty == null ? 0 : counterparty!.hashCode) +
      (currency.hashCode) +
      (direction.hashCode) +
      (fxRate == null ? 0 : fxRate!.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (merchant == null ? 0 : merchant!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (occurredAt == null ? 0 : occurredAt!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode);

  @override
  String toString() =>
      'CreateTransactionRequest[accountId=$accountId, amount=$amount, counterparty=$counterparty, currency=$currency, direction=$direction, fxRate=$fxRate, intentBucket=$intentBucket, merchant=$merchant, note=$note, occurredAt=$occurredAt, primaryCategoryId=$primaryCategoryId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'account_id'] = this.accountId;
    json[r'amount'] = this.amount;
    if (this.counterparty != null) {
      json[r'counterparty'] = this.counterparty;
    } else {
      json[r'counterparty'] = null;
    }
    json[r'currency'] = this.currency;
    json[r'direction'] = this.direction;
    if (this.fxRate != null) {
      json[r'fx_rate'] = this.fxRate;
    } else {
      json[r'fx_rate'] = null;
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
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.occurredAt != null) {
      json[r'occurred_at'] = this.occurredAt;
    } else {
      json[r'occurred_at'] = null;
    }
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    return json;
  }

  /// Returns a new [CreateTransactionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateTransactionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateTransactionRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateTransactionRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateTransactionRequest(
        accountId: mapValueOfType<String>(json, r'account_id')!,
        amount: mapValueOfType<String>(json, r'amount')!,
        counterparty: mapValueOfType<String>(json, r'counterparty'),
        currency: mapValueOfType<String>(json, r'currency')!,
        direction: mapValueOfType<String>(json, r'direction')!,
        fxRate: mapValueOfType<String>(json, r'fx_rate'),
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        merchant: mapValueOfType<String>(json, r'merchant'),
        note: mapValueOfType<String>(json, r'note'),
        occurredAt: mapValueOfType<String>(json, r'occurred_at'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
      );
    }
    return null;
  }

  static List<CreateTransactionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateTransactionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateTransactionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateTransactionRequest> mapFromJson(dynamic json) {
    final map = <String, CreateTransactionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateTransactionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateTransactionRequest-objects as value to a dart map
  static Map<String, List<CreateTransactionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateTransactionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateTransactionRequest.listFromJson(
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
    'currency',
    'direction',
  };
}
