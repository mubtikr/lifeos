//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SyncSummaryDto {
  /// Returns a new [SyncSummaryDto] instance.
  SyncSummaryDto({
    required this.ingested,
    required this.skipped,
    required this.updated,
  });

  /// Tasks inserted.
  ///
  /// Minimum value: 0
  int ingested;

  /// Deltas that matched the stored row (idempotent replay).
  ///
  /// Minimum value: 0
  int skipped;

  /// Tasks updated.
  ///
  /// Minimum value: 0
  int updated;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncSummaryDto &&
          other.ingested == ingested &&
          other.skipped == skipped &&
          other.updated == updated;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (ingested.hashCode) + (skipped.hashCode) + (updated.hashCode);

  @override
  String toString() =>
      'SyncSummaryDto[ingested=$ingested, skipped=$skipped, updated=$updated]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'ingested'] = this.ingested;
    json[r'skipped'] = this.skipped;
    json[r'updated'] = this.updated;
    return json;
  }

  /// Returns a new [SyncSummaryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SyncSummaryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SyncSummaryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SyncSummaryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SyncSummaryDto(
        ingested: mapValueOfType<int>(json, r'ingested')!,
        skipped: mapValueOfType<int>(json, r'skipped')!,
        updated: mapValueOfType<int>(json, r'updated')!,
      );
    }
    return null;
  }

  static List<SyncSummaryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SyncSummaryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SyncSummaryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SyncSummaryDto> mapFromJson(dynamic json) {
    final map = <String, SyncSummaryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SyncSummaryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SyncSummaryDto-objects as value to a dart map
  static Map<String, List<SyncSummaryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SyncSummaryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SyncSummaryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'ingested',
    'skipped',
    'updated',
  };
}
