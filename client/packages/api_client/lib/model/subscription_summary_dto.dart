//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubscriptionSummaryDto {
  /// Returns a new [SubscriptionSummaryDto] instance.
  SubscriptionSummaryDto({
    required this.catalogItems,
    required this.subscription,
  });

  /// Number of indexed included courses.
  int catalogItems;

  /// The subscription.
  SubscriptionDto subscription;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionSummaryDto &&
          other.catalogItems == catalogItems &&
          other.subscription == subscription;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (catalogItems.hashCode) + (subscription.hashCode);

  @override
  String toString() =>
      'SubscriptionSummaryDto[catalogItems=$catalogItems, subscription=$subscription]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'catalog_items'] = this.catalogItems;
    json[r'subscription'] = this.subscription;
    return json;
  }

  /// Returns a new [SubscriptionSummaryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubscriptionSummaryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SubscriptionSummaryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SubscriptionSummaryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SubscriptionSummaryDto(
        catalogItems: mapValueOfType<int>(json, r'catalog_items')!,
        subscription: SubscriptionDto.fromJson(json[r'subscription'])!,
      );
    }
    return null;
  }

  static List<SubscriptionSummaryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SubscriptionSummaryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubscriptionSummaryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubscriptionSummaryDto> mapFromJson(dynamic json) {
    final map = <String, SubscriptionSummaryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubscriptionSummaryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubscriptionSummaryDto-objects as value to a dart map
  static Map<String, List<SubscriptionSummaryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SubscriptionSummaryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubscriptionSummaryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'catalog_items',
    'subscription',
  };
}
