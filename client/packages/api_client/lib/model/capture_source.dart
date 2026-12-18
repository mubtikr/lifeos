//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CaptureSource {
  /// Returns a new [CaptureSource] instance.
  CaptureSource({
    required this.rawText,
    required this.sourceKind,
    required this.direction,
    required this.text,
    required this.amount,
    this.counterparty,
    required this.currency,
    this.intentBucket,
    this.merchant,
    this.note,
    this.occurredAt,
    this.primaryCategoryId,
  });

  /// Verbatim SMS body.
  String rawText;

  CaptureSourceSourceKindEnum sourceKind;

  /// `debit` or `credit`.
  String direction;

  /// Verbatim quick-add text.
  String text;

  /// Decimal string, e.g. `185.00`.
  String amount;

  /// Counterparty handle or phone.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? counterparty;

  /// ISO-4217 code: EGP, USD, EUR, SAR.
  String currency;

  /// Intent bucket wire value.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? intentBucket;

  /// Merchant display name.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? merchant;

  /// Optional free-form note.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? note;

  /// Optional RFC 3339 occurrence timestamp.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? occurredAt;

  /// Optional primary life category.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? primaryCategoryId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CaptureSource &&
          other.rawText == rawText &&
          other.sourceKind == sourceKind &&
          other.direction == direction &&
          other.text == text &&
          other.amount == amount &&
          other.counterparty == counterparty &&
          other.currency == currency &&
          other.intentBucket == intentBucket &&
          other.merchant == merchant &&
          other.note == note &&
          other.occurredAt == occurredAt &&
          other.primaryCategoryId == primaryCategoryId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (rawText.hashCode) +
      (sourceKind.hashCode) +
      (direction.hashCode) +
      (text.hashCode) +
      (amount.hashCode) +
      (counterparty == null ? 0 : counterparty!.hashCode) +
      (currency.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (merchant == null ? 0 : merchant!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (occurredAt == null ? 0 : occurredAt!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode);

  @override
  String toString() =>
      'CaptureSource[rawText=$rawText, sourceKind=$sourceKind, direction=$direction, text=$text, amount=$amount, counterparty=$counterparty, currency=$currency, intentBucket=$intentBucket, merchant=$merchant, note=$note, occurredAt=$occurredAt, primaryCategoryId=$primaryCategoryId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'raw_text'] = this.rawText;
    json[r'source_kind'] = this.sourceKind;
    json[r'direction'] = this.direction;
    json[r'text'] = this.text;
    json[r'amount'] = this.amount;
    if (this.counterparty != null) {
      json[r'counterparty'] = this.counterparty;
    } else {
      json[r'counterparty'] = null;
    }
    json[r'currency'] = this.currency;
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

  /// Returns a new [CaptureSource] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CaptureSource? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CaptureSource[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CaptureSource[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CaptureSource(
        rawText: mapValueOfType<String>(json, r'raw_text')!,
        sourceKind: CaptureSourceSourceKindEnum.fromJson(json[r'source_kind'])!,
        direction: mapValueOfType<String>(json, r'direction')!,
        text: mapValueOfType<String>(json, r'text')!,
        amount: mapValueOfType<String>(json, r'amount')!,
        counterparty: mapValueOfType<String>(json, r'counterparty'),
        currency: mapValueOfType<String>(json, r'currency')!,
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        merchant: mapValueOfType<String>(json, r'merchant'),
        note: mapValueOfType<String>(json, r'note'),
        occurredAt: mapValueOfType<String>(json, r'occurred_at'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
      );
    }
    return null;
  }

  static List<CaptureSource> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureSource>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureSource.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CaptureSource> mapFromJson(dynamic json) {
    final map = <String, CaptureSource>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CaptureSource.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CaptureSource-objects as value to a dart map
  static Map<String, List<CaptureSource>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CaptureSource>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CaptureSource.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'raw_text',
    'source_kind',
    'direction',
    'text',
    'amount',
    'currency',
  };
}

class CaptureSourceSourceKindEnum {
  /// Instantiate a new enum with the provided [value].
  const CaptureSourceSourceKindEnum._(this.value);

  /// The underlying value of this enum member.
  final String value;

  @override
  String toString() => value;

  String toJson() => value;

  static const structured = CaptureSourceSourceKindEnum._(r'structured');

  /// List of all possible values in this [enum][CaptureSourceSourceKindEnum].
  static const values = <CaptureSourceSourceKindEnum>[
    structured,
  ];

  static CaptureSourceSourceKindEnum? fromJson(dynamic value) =>
      CaptureSourceSourceKindEnumTypeTransformer().decode(value);

  static List<CaptureSourceSourceKindEnum> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureSourceSourceKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureSourceSourceKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CaptureSourceSourceKindEnum] to String,
/// and [decode] dynamic data back to [CaptureSourceSourceKindEnum].
class CaptureSourceSourceKindEnumTypeTransformer {
  factory CaptureSourceSourceKindEnumTypeTransformer() =>
      _instance ??= const CaptureSourceSourceKindEnumTypeTransformer._();

  const CaptureSourceSourceKindEnumTypeTransformer._();

  String encode(CaptureSourceSourceKindEnum data) => data.value;

  /// Decodes a [dynamic value][data] to a CaptureSourceSourceKindEnum.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CaptureSourceSourceKindEnum? decode(dynamic data, {bool allowNull = true}) {
    if (data != null) {
      switch (data) {
        case r'structured':
          return CaptureSourceSourceKindEnum.structured;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// Singleton [CaptureSourceSourceKindEnumTypeTransformer] instance.
  static CaptureSourceSourceKindEnumTypeTransformer? _instance;
}
