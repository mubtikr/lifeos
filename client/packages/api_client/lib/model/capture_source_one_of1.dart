//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CaptureSourceOneOf1 {
  /// Returns a new [CaptureSourceOneOf1] instance.
  CaptureSourceOneOf1({
    this.direction,
    required this.sourceKind,
    required this.text,
  });

  /// Optional direction override (`debit` default or `credit`).
  String? direction;

  CaptureSourceOneOf1SourceKindEnum sourceKind;

  /// Verbatim quick-add text.
  String text;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CaptureSourceOneOf1 &&
          other.direction == direction &&
          other.sourceKind == sourceKind &&
          other.text == text;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (direction == null ? 0 : direction!.hashCode) +
      (sourceKind.hashCode) +
      (text.hashCode);

  @override
  String toString() =>
      'CaptureSourceOneOf1[direction=$direction, sourceKind=$sourceKind, text=$text]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.direction != null) {
      json[r'direction'] = this.direction;
    } else {
      json[r'direction'] = null;
    }
    json[r'source_kind'] = this.sourceKind;
    json[r'text'] = this.text;
    return json;
  }

  /// Returns a new [CaptureSourceOneOf1] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CaptureSourceOneOf1? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CaptureSourceOneOf1[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CaptureSourceOneOf1[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CaptureSourceOneOf1(
        direction: mapValueOfType<String>(json, r'direction'),
        sourceKind:
            CaptureSourceOneOf1SourceKindEnum.fromJson(json[r'source_kind'])!,
        text: mapValueOfType<String>(json, r'text')!,
      );
    }
    return null;
  }

  static List<CaptureSourceOneOf1> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureSourceOneOf1>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureSourceOneOf1.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CaptureSourceOneOf1> mapFromJson(dynamic json) {
    final map = <String, CaptureSourceOneOf1>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CaptureSourceOneOf1.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CaptureSourceOneOf1-objects as value to a dart map
  static Map<String, List<CaptureSourceOneOf1>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CaptureSourceOneOf1>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CaptureSourceOneOf1.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'source_kind',
    'text',
  };
}

class CaptureSourceOneOf1SourceKindEnum {
  /// Instantiate a new enum with the provided [value].
  const CaptureSourceOneOf1SourceKindEnum._(this.value);

  /// The underlying value of this enum member.
  final String value;

  @override
  String toString() => value;

  String toJson() => value;

  static const quickAdd = CaptureSourceOneOf1SourceKindEnum._(r'quick_add');

  /// List of all possible values in this [enum][CaptureSourceOneOf1SourceKindEnum].
  static const values = <CaptureSourceOneOf1SourceKindEnum>[
    quickAdd,
  ];

  static CaptureSourceOneOf1SourceKindEnum? fromJson(dynamic value) =>
      CaptureSourceOneOf1SourceKindEnumTypeTransformer().decode(value);

  static List<CaptureSourceOneOf1SourceKindEnum> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CaptureSourceOneOf1SourceKindEnum>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CaptureSourceOneOf1SourceKindEnum.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }
}

/// Transformation class that can [encode] an instance of [CaptureSourceOneOf1SourceKindEnum] to String,
/// and [decode] dynamic data back to [CaptureSourceOneOf1SourceKindEnum].
class CaptureSourceOneOf1SourceKindEnumTypeTransformer {
  factory CaptureSourceOneOf1SourceKindEnumTypeTransformer() =>
      _instance ??= const CaptureSourceOneOf1SourceKindEnumTypeTransformer._();

  const CaptureSourceOneOf1SourceKindEnumTypeTransformer._();

  String encode(CaptureSourceOneOf1SourceKindEnum data) => data.value;

  /// Decodes a [dynamic value][data] to a CaptureSourceOneOf1SourceKindEnum.
  ///
  /// If [allowNull] is true and the [dynamic value][data] cannot be decoded successfully,
  /// then null is returned. However, if [allowNull] is false and the [dynamic value][data]
  /// cannot be decoded successfully, then an [UnimplementedError] is thrown.
  ///
  /// The [allowNull] is very handy when an API changes and a new enum value is added or removed,
  /// and users are still using an old app with the old code.
  CaptureSourceOneOf1SourceKindEnum? decode(dynamic data,
      {bool allowNull = true}) {
    if (data != null) {
      switch (data) {
        case r'quick_add':
          return CaptureSourceOneOf1SourceKindEnum.quickAdd;
        default:
          if (!allowNull) {
            throw ArgumentError('Unknown enum value to decode: $data');
          }
      }
    }
    return null;
  }

  /// Singleton [CaptureSourceOneOf1SourceKindEnumTypeTransformer] instance.
  static CaptureSourceOneOf1SourceKindEnumTypeTransformer? _instance;
}
