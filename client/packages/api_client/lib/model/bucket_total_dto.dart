//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BucketTotalDto {
  /// Returns a new [BucketTotalDto] instance.
  BucketTotalDto({
    required this.bucket,
    required this.shareBps,
    required this.total,
  });

  /// Intent bucket wire value.
  String bucket;

  /// Share of positive bucket totals in basis points (0..=10000).
  int shareBps;

  /// Exact signed net outflow.
  String total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BucketTotalDto &&
          other.bucket == bucket &&
          other.shareBps == shareBps &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (bucket.hashCode) + (shareBps.hashCode) + (total.hashCode);

  @override
  String toString() =>
      'BucketTotalDto[bucket=$bucket, shareBps=$shareBps, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'bucket'] = this.bucket;
    json[r'share_bps'] = this.shareBps;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [BucketTotalDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BucketTotalDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BucketTotalDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BucketTotalDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BucketTotalDto(
        bucket: mapValueOfType<String>(json, r'bucket')!,
        shareBps: mapValueOfType<int>(json, r'share_bps')!,
        total: mapValueOfType<String>(json, r'total')!,
      );
    }
    return null;
  }

  static List<BucketTotalDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BucketTotalDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BucketTotalDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BucketTotalDto> mapFromJson(dynamic json) {
    final map = <String, BucketTotalDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BucketTotalDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BucketTotalDto-objects as value to a dart map
  static Map<String, List<BucketTotalDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BucketTotalDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BucketTotalDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'bucket',
    'share_bps',
    'total',
  };
}
