//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubscriptionsModuleDto {
  /// Returns a new [SubscriptionsModuleDto] instance.
  SubscriptionsModuleDto({
    required this.renewalCount,
  });

  /// Active subscriptions renewing within 30 days.
  int renewalCount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionsModuleDto && other.renewalCount == renewalCount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (renewalCount.hashCode);

  @override
  String toString() => 'SubscriptionsModuleDto[renewalCount=$renewalCount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'renewal_count'] = this.renewalCount;
    return json;
  }

  /// Returns a new [SubscriptionsModuleDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubscriptionsModuleDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SubscriptionsModuleDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SubscriptionsModuleDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SubscriptionsModuleDto(
        renewalCount: mapValueOfType<int>(json, r'renewal_count')!,
      );
    }
    return null;
  }

  static List<SubscriptionsModuleDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SubscriptionsModuleDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubscriptionsModuleDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubscriptionsModuleDto> mapFromJson(dynamic json) {
    final map = <String, SubscriptionsModuleDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubscriptionsModuleDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubscriptionsModuleDto-objects as value to a dart map
  static Map<String, List<SubscriptionsModuleDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SubscriptionsModuleDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubscriptionsModuleDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'renewal_count',
  };
}
