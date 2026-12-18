//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuotaDto {
  /// Returns a new [QuotaDto] instance.
  QuotaDto({
    this.buckets = const [],
    required this.deferThresholdPct,
    this.windows = const [],
  });

  /// Reserved purpose buckets.
  List<QuotaBucketDto> buckets;

  /// Weekly review deferral threshold (85%).
  double deferThresholdPct;

  /// Rolling windows.
  List<QuotaWindowDto> windows;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuotaDto &&
          _deepEquality.equals(other.buckets, buckets) &&
          other.deferThresholdPct == deferThresholdPct &&
          _deepEquality.equals(other.windows, windows);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (buckets.hashCode) + (deferThresholdPct.hashCode) + (windows.hashCode);

  @override
  String toString() =>
      'QuotaDto[buckets=$buckets, deferThresholdPct=$deferThresholdPct, windows=$windows]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'buckets'] = this.buckets;
    json[r'defer_threshold_pct'] = this.deferThresholdPct;
    json[r'windows'] = this.windows;
    return json;
  }

  /// Returns a new [QuotaDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuotaDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "QuotaDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "QuotaDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return QuotaDto(
        buckets: QuotaBucketDto.listFromJson(json[r'buckets']),
        deferThresholdPct:
            mapValueOfType<double>(json, r'defer_threshold_pct')!,
        windows: QuotaWindowDto.listFromJson(json[r'windows']),
      );
    }
    return null;
  }

  static List<QuotaDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <QuotaDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuotaDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuotaDto> mapFromJson(dynamic json) {
    final map = <String, QuotaDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuotaDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuotaDto-objects as value to a dart map
  static Map<String, List<QuotaDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<QuotaDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuotaDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'buckets',
    'defer_threshold_pct',
    'windows',
  };
}
