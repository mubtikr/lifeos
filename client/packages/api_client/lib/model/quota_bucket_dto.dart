//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuotaBucketDto {
  /// Returns a new [QuotaBucketDto] instance.
  QuotaBucketDto({
    required this.bucketCapPct,
    required this.purpose,
    required this.remainingPct,
    this.resetsAt,
    required this.usedPct,
  });

  /// Reserved share of the monthly pool (60/30/10).
  ///
  /// Minimum value: 0
  int bucketCapPct;

  /// Purpose bucket (`interactive`, `weekly_review`, `escalation`).
  String purpose;

  /// Remaining percentage before the bucket cap.
  double remainingPct;

  /// Instant the monthly usage rolls out, when known.
  DateTime? resetsAt;

  /// Usage percentage of the monthly pool.
  double usedPct;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuotaBucketDto &&
          other.bucketCapPct == bucketCapPct &&
          other.purpose == purpose &&
          other.remainingPct == remainingPct &&
          other.resetsAt == resetsAt &&
          other.usedPct == usedPct;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (bucketCapPct.hashCode) +
      (purpose.hashCode) +
      (remainingPct.hashCode) +
      (resetsAt == null ? 0 : resetsAt!.hashCode) +
      (usedPct.hashCode);

  @override
  String toString() =>
      'QuotaBucketDto[bucketCapPct=$bucketCapPct, purpose=$purpose, remainingPct=$remainingPct, resetsAt=$resetsAt, usedPct=$usedPct]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'bucket_cap_pct'] = this.bucketCapPct;
    json[r'purpose'] = this.purpose;
    json[r'remaining_pct'] = this.remainingPct;
    if (this.resetsAt != null) {
      json[r'resets_at'] = this.resetsAt!.toUtc().toIso8601String();
    } else {
      json[r'resets_at'] = null;
    }
    json[r'used_pct'] = this.usedPct;
    return json;
  }

  /// Returns a new [QuotaBucketDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuotaBucketDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "QuotaBucketDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "QuotaBucketDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return QuotaBucketDto(
        bucketCapPct: mapValueOfType<int>(json, r'bucket_cap_pct')!,
        purpose: mapValueOfType<String>(json, r'purpose')!,
        remainingPct: mapValueOfType<double>(json, r'remaining_pct')!,
        resetsAt: mapDateTime(json, r'resets_at', r''),
        usedPct: mapValueOfType<double>(json, r'used_pct')!,
      );
    }
    return null;
  }

  static List<QuotaBucketDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <QuotaBucketDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuotaBucketDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuotaBucketDto> mapFromJson(dynamic json) {
    final map = <String, QuotaBucketDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuotaBucketDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuotaBucketDto-objects as value to a dart map
  static Map<String, List<QuotaBucketDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<QuotaBucketDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuotaBucketDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'bucket_cap_pct',
    'purpose',
    'remaining_pct',
    'used_pct',
  };
}
