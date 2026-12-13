//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CaptureSourceOneOf {
  /// Returns a new [CaptureSourceOneOf] instance.
  CaptureSourceOneOf({
    required this.rawText,
    required this.sourceKind,
  });

  /// Verbatim SMS body.
  String rawText;

  CaptureSourceOneOfSourceKindEnum sourceKind;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CaptureSourceOneOf &&
          other.rawText == rawText &&
          other.sourceKind == sourceKind;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (rawText.hashCode) + (sourceKind.hashCode);

  @override
  String toString() =>
      'CaptureSourceOneOf[rawText=$rawText, sourceKind=$sourceKind]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'raw_text'] = this.rawText;
    json[r'source_kind'] = this.sourceKind;
    return json;
  }

  /// Returns a new [CaptureSourceOneOf] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CaptureSourceOneOf? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CaptureSourceOneOf[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CaptureSourceOneOf[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CaptureSourceOneOf(
        rawText: mapValueOfType<String>(json, r'raw_text')!,
        sourceKind:
            CaptureSourceOneOfSourceKindEnum.fromJson(json[r'source_kind'])!,
      );
    }
    return null;
  }

  static List<CaptureSourceOneOf> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureSourceOneOf>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureSourceOneOf.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CaptureSourceOneOf> mapFromJson(dynamic json) {
    final map = <String, CaptureSourceOneOf>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CaptureSourceOneOf.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CaptureSourceOneOf-objects as value to a dart map
  static Map<String, List<CaptureSourceOneOf>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CaptureSourceOneOf>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CaptureSourceOneOf.listFromJson(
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
  };
}

class CaptureSourceOneOfSourceKindEnum {
  /// Instantiate a new enum with the provided [value].
  const CaptureSourceOneOfSourceKindEnum._(this.value);

  /// The underlying value of this enum member.
  final String value;

  @override
  String toString() => value;

  String toJson() => value;

  static const sms = CaptureSourceOneOfSourceKindEnum._(r'sms');

  /// List of all possible values in this [enum][CaptureSourceOneOfSourceKindEnum].
  static const values = <CaptureSourceOneOfSourceKindEnum>[
    sms,
  ];

  static CaptureSourceOneOfSourceKindEnum? fromJson(dynamic value) =>
      CaptureSourceOneOfSourceKindEnumTypeTransformer().decode(value);

  static List<CaptureSourceOneOfSourceKindEnum> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureSourceOneOfSourceKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureSourceOneOfSourceKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CaptureSourceOneOfSourceKindEnum] to String,
/// and [decode] dynamic data back to [CaptureSourceOneOfSourceKindEnum].
class CaptureSourceOneOfSourceKindEnumTypeTransformer {
  factory CaptureSourceOneOfSourceKindEnumTypeTransformer() =>
      _instance ??= const CaptureSourceOneOfSourceKindEnumTypeTransformer._();

  const CaptureSourceOneOfSourceKindEnumTypeTransformer._();

  String encode(CaptureSourceOneOfSourceKindEnum data) => data.value;

  /// Decodes a [dynamic value][data] to a CaptureSourceOneOfSourceKindEnum.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CaptureSourceOneOfSourceKindEnum? decode(dynamic data,
      {bool allowNull = true}) {
    if (data != null) {
      switch (data) {
        case r'sms':
          return CaptureSourceOneOfSourceKindEnum.sms;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// Singleton [CaptureSourceOneOfSourceKindEnumTypeTransformer] instance.
  static CaptureSourceOneOfSourceKindEnumTypeTransformer? _instance;
}
