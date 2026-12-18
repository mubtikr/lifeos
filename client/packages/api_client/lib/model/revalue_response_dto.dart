//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RevalueResponseDto {
  /// Returns a new [RevalueResponseDto] instance.
  RevalueResponseDto({
    required this.asset,
    required this.band,
    required this.fromCache,
  });

  /// Updated asset.
  AssetDto asset;

  /// Sanitized market band.
  ValuationBandDto band;

  /// True when served from the 30-day cache.
  bool fromCache;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RevalueResponseDto &&
          other.asset == asset &&
          other.band == band &&
          other.fromCache == fromCache;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (asset.hashCode) + (band.hashCode) + (fromCache.hashCode);

  @override
  String toString() =>
      'RevalueResponseDto[asset=$asset, band=$band, fromCache=$fromCache]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'asset'] = this.asset;
    json[r'band'] = this.band;
    json[r'from_cache'] = this.fromCache;
    return json;
  }

  /// Returns a new [RevalueResponseDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RevalueResponseDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RevalueResponseDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RevalueResponseDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RevalueResponseDto(
        asset: AssetDto.fromJson(json[r'asset'])!,
        band: ValuationBandDto.fromJson(json[r'band'])!,
        fromCache: mapValueOfType<bool>(json, r'from_cache')!,
      );
    }
    return null;
  }

  static List<RevalueResponseDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RevalueResponseDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RevalueResponseDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RevalueResponseDto> mapFromJson(dynamic json) {
    final map = <String, RevalueResponseDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RevalueResponseDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RevalueResponseDto-objects as value to a dart map
  static Map<String, List<RevalueResponseDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RevalueResponseDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RevalueResponseDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'asset',
    'band',
    'from_cache',
  };
}
