//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ValuationBandDto {
  /// Returns a new [ValuationBandDto] instance.
  ValuationBandDto({
    required this.high,
    required this.low,
    required this.median,
    required this.rejectedCount,
    required this.sampleCount,
    this.sourceUrls = const [],
  });

  /// High edge of the trimmed band.
  String high;

  /// Low edge of the trimmed band.
  String low;

  /// Median of the trimmed band.
  String median;

  /// Rejected (junk/dummy) listing count.
  ///
  /// Minimum value: 0
  int rejectedCount;

  /// Accepted listing count.
  ///
  /// Minimum value: 0
  int sampleCount;

  /// Clickable source URLs of accepted listings.
  List<String> sourceUrls;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ValuationBandDto &&
          other.high == high &&
          other.low == low &&
          other.median == median &&
          other.rejectedCount == rejectedCount &&
          other.sampleCount == sampleCount &&
          _deepEquality.equals(other.sourceUrls, sourceUrls);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (high.hashCode) +
      (low.hashCode) +
      (median.hashCode) +
      (rejectedCount.hashCode) +
      (sampleCount.hashCode) +
      (sourceUrls.hashCode);

  @override
  String toString() =>
      'ValuationBandDto[high=$high, low=$low, median=$median, rejectedCount=$rejectedCount, sampleCount=$sampleCount, sourceUrls=$sourceUrls]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'high'] = this.high;
    json[r'low'] = this.low;
    json[r'median'] = this.median;
    json[r'rejected_count'] = this.rejectedCount;
    json[r'sample_count'] = this.sampleCount;
    json[r'source_urls'] = this.sourceUrls;
    return json;
  }

  /// Returns a new [ValuationBandDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ValuationBandDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ValuationBandDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ValuationBandDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ValuationBandDto(
        high: mapValueOfType<String>(json, r'high')!,
        low: mapValueOfType<String>(json, r'low')!,
        median: mapValueOfType<String>(json, r'median')!,
        rejectedCount: mapValueOfType<int>(json, r'rejected_count')!,
        sampleCount: mapValueOfType<int>(json, r'sample_count')!,
        sourceUrls: json[r'source_urls'] is Iterable
            ? (json[r'source_urls'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<ValuationBandDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ValuationBandDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ValuationBandDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ValuationBandDto> mapFromJson(dynamic json) {
    final map = <String, ValuationBandDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ValuationBandDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ValuationBandDto-objects as value to a dart map
  static Map<String, List<ValuationBandDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ValuationBandDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ValuationBandDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'high',
    'low',
    'median',
    'rejected_count',
    'sample_count',
    'source_urls',
  };
}
