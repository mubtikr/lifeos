//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CaptureSourceOneOf2 {
  /// Returns a new [CaptureSourceOneOf2] instance.
  CaptureSourceOneOf2({
    required this.amount,
    this.counterparty,
    required this.currency,
    required this.direction,
    this.intentBucket,
    this.merchant,
    this.note,
    this.occurredAt,
    this.primaryCategoryId,
    required this.sourceKind,
  });

  /// Decimal string, e.g. `185.00`.
  String amount;

  /// Counterparty handle or phone.
  String? counterparty;

  /// ISO-4217 code: EGP, USD, EUR, SAR.
  String currency;

  /// `debit` or `credit`.
  String direction;

  /// Intent bucket wire value.
  String? intentBucket;

  /// Merchant display name.
  String? merchant;

  /// Optional free-form note.
  String? note;

  /// Optional RFC 3339 occurrence timestamp.
  String? occurredAt;

  /// Optional primary life category.
  String? primaryCategoryId;

  CaptureSourceOneOf2SourceKindEnum sourceKind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CaptureSourceOneOf2 &&
          other.amount == amount &&
          other.counterparty == counterparty &&
          other.currency == currency &&
          other.direction == direction &&
          other.intentBucket == intentBucket &&
          other.merchant == merchant &&
          other.note == note &&
          other.occurredAt == occurredAt &&
          other.primaryCategoryId == primaryCategoryId &&
          other.sourceKind == sourceKind;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (amount.hashCode) +
      (counterparty == null ? 0 : counterparty!.hashCode) +
      (currency.hashCode) +
      (direction.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (merchant == null ? 0 : merchant!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (occurredAt == null ? 0 : occurredAt!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (sourceKind.hashCode);

  @override
  String toString() =>
      'CaptureSourceOneOf2[amount=$amount, counterparty=$counterparty, currency=$currency, direction=$direction, intentBucket=$intentBucket, merchant=$merchant, note=$note, occurredAt=$occurredAt, primaryCategoryId=$primaryCategoryId, sourceKind=$sourceKind]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'amount'] = this.amount;
    if (this.counterparty != null) {
      json[r'counterparty'] = this.counterparty;
    } else {
      json[r'counterparty'] = null;
    }
    json[r'currency'] = this.currency;
    json[r'direction'] = this.direction;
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
    json[r'source_kind'] = this.sourceKind;
    return json;
  }

  /// Returns a new [CaptureSourceOneOf2] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CaptureSourceOneOf2? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CaptureSourceOneOf2[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CaptureSourceOneOf2[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CaptureSourceOneOf2(
        amount: mapValueOfType<String>(json, r'amount')!,
        counterparty: mapValueOfType<String>(json, r'counterparty'),
        currency: mapValueOfType<String>(json, r'currency')!,
        direction: mapValueOfType<String>(json, r'direction')!,
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        merchant: mapValueOfType<String>(json, r'merchant'),
        note: mapValueOfType<String>(json, r'note'),
        occurredAt: mapValueOfType<String>(json, r'occurred_at'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        sourceKind:
            CaptureSourceOneOf2SourceKindEnum.fromJson(json[r'source_kind'])!,
      );
    }
    return null;
  }

  static List<CaptureSourceOneOf2> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureSourceOneOf2>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureSourceOneOf2.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CaptureSourceOneOf2> mapFromJson(dynamic json) {
    final map = <String, CaptureSourceOneOf2>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CaptureSourceOneOf2.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CaptureSourceOneOf2-objects as value to a dart map
  static Map<String, List<CaptureSourceOneOf2>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CaptureSourceOneOf2>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CaptureSourceOneOf2.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'amount',
    'currency',
    'direction',
    'source_kind',
  };
}

class CaptureSourceOneOf2SourceKindEnum {
  /// Instantiate a new enum with the provided [value].
  const CaptureSourceOneOf2SourceKindEnum._(this.value);

  /// The underlying value of this enum member.
  final String value;

  @override
  String toString() => value;

  String toJson() => value;

  static const structured = CaptureSourceOneOf2SourceKindEnum._(r'structured');

  /// List of all possible values in this [enum][CaptureSourceOneOf2SourceKindEnum].
  static const values = <CaptureSourceOneOf2SourceKindEnum>[
    structured,
  ];

  static CaptureSourceOneOf2SourceKindEnum? fromJson(dynamic value) =>
      CaptureSourceOneOf2SourceKindEnumTypeTransformer().decode(value);

  static List<CaptureSourceOneOf2SourceKindEnum> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureSourceOneOf2SourceKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureSourceOneOf2SourceKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CaptureSourceOneOf2SourceKindEnum] to String,
/// and [decode] dynamic data back to [CaptureSourceOneOf2SourceKindEnum].
class CaptureSourceOneOf2SourceKindEnumTypeTransformer {
  factory CaptureSourceOneOf2SourceKindEnumTypeTransformer() =>
      _instance ??= const CaptureSourceOneOf2SourceKindEnumTypeTransformer._();

  const CaptureSourceOneOf2SourceKindEnumTypeTransformer._();

  String encode(CaptureSourceOneOf2SourceKindEnum data) => data.value;

  /// Decodes a [dynamic value][data] to a CaptureSourceOneOf2SourceKindEnum.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CaptureSourceOneOf2SourceKindEnum? decode(dynamic data,
      {bool allowNull = true}) {
    if (data != null) {
      switch (data) {
        case r'structured':
          return CaptureSourceOneOf2SourceKindEnum.structured;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// Singleton [CaptureSourceOneOf2SourceKindEnumTypeTransformer] instance.
  static CaptureSourceOneOf2SourceKindEnumTypeTransformer? _instance;
}
