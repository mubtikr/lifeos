//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class NetWorthAllocationDto {
  /// Returns a new [NetWorthAllocationDto] instance.
  NetWorthAllocationDto({
    required this.appreciatingAssets,
    required this.businessRunway,
    required this.depreciatingAssets,
    required this.liquidCash,
    required this.totalNetWorth,
  });

  /// Appreciating + income-producing assets.
  String appreciatingAssets;

  /// Protected business runway.
  String businessRunway;

  /// Depreciating assets.
  String depreciatingAssets;

  /// Cash + bank + wallet balances.
  String liquidCash;

  /// Total net worth.
  String totalNetWorth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NetWorthAllocationDto &&
          other.appreciatingAssets == appreciatingAssets &&
          other.businessRunway == businessRunway &&
          other.depreciatingAssets == depreciatingAssets &&
          other.liquidCash == liquidCash &&
          other.totalNetWorth == totalNetWorth;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (appreciatingAssets.hashCode) +
      (businessRunway.hashCode) +
      (depreciatingAssets.hashCode) +
      (liquidCash.hashCode) +
      (totalNetWorth.hashCode);

  @override
  String toString() =>
      'NetWorthAllocationDto[appreciatingAssets=$appreciatingAssets, businessRunway=$businessRunway, depreciatingAssets=$depreciatingAssets, liquidCash=$liquidCash, totalNetWorth=$totalNetWorth]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'appreciating_assets'] = this.appreciatingAssets;
    json[r'business_runway'] = this.businessRunway;
    json[r'depreciating_assets'] = this.depreciatingAssets;
    json[r'liquid_cash'] = this.liquidCash;
    json[r'total_net_worth'] = this.totalNetWorth;
    return json;
  }

  /// Returns a new [NetWorthAllocationDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static NetWorthAllocationDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "NetWorthAllocationDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "NetWorthAllocationDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return NetWorthAllocationDto(
        appreciatingAssets:
            mapValueOfType<String>(json, r'appreciating_assets')!,
        businessRunway: mapValueOfType<String>(json, r'business_runway')!,
        depreciatingAssets:
            mapValueOfType<String>(json, r'depreciating_assets')!,
        liquidCash: mapValueOfType<String>(json, r'liquid_cash')!,
        totalNetWorth: mapValueOfType<String>(json, r'total_net_worth')!,
      );
    }
    return null;
  }

  static List<NetWorthAllocationDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <NetWorthAllocationDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = NetWorthAllocationDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, NetWorthAllocationDto> mapFromJson(dynamic json) {
    final map = <String, NetWorthAllocationDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = NetWorthAllocationDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of NetWorthAllocationDto-objects as value to a dart map
  static Map<String, List<NetWorthAllocationDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<NetWorthAllocationDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = NetWorthAllocationDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'appreciating_assets',
    'business_runway',
    'depreciating_assets',
    'liquid_cash',
    'total_net_worth',
  };
}
