//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CatalogHitDto {
  /// Returns a new [CatalogHitDto] instance.
  CatalogHitDto({
    required this.cost,
    required this.currency,
    required this.item,
    required this.providerName,
  });

  /// Subscription per-cycle cost.
  String cost;

  /// Currency.
  String currency;

  /// Included course.
  CatalogItemDto item;

  /// Subscription provider.
  String providerName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogHitDto &&
          other.cost == cost &&
          other.currency == currency &&
          other.item == item &&
          other.providerName == providerName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (cost.hashCode) +
      (currency.hashCode) +
      (item.hashCode) +
      (providerName.hashCode);

  @override
  String toString() =>
      'CatalogHitDto[cost=$cost, currency=$currency, item=$item, providerName=$providerName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'cost'] = this.cost;
    json[r'currency'] = this.currency;
    json[r'item'] = this.item;
    json[r'provider_name'] = this.providerName;
    return json;
  }

  /// Returns a new [CatalogHitDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CatalogHitDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CatalogHitDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CatalogHitDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CatalogHitDto(
        cost: mapValueOfType<String>(json, r'cost')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        item: CatalogItemDto.fromJson(json[r'item'])!,
        providerName: mapValueOfType<String>(json, r'provider_name')!,
      );
    }
    return null;
  }

  static List<CatalogHitDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CatalogHitDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CatalogHitDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CatalogHitDto> mapFromJson(dynamic json) {
    final map = <String, CatalogHitDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CatalogHitDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CatalogHitDto-objects as value to a dart map
  static Map<String, List<CatalogHitDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CatalogHitDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CatalogHitDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'cost',
    'currency',
    'item',
    'provider_name',
  };
}
