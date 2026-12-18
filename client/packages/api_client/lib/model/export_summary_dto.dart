//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportSummaryDto {
  /// Returns a new [ExportSummaryDto] instance.
  ExportSummaryDto({
    this.counts = const {},
    required this.format,
    required this.generatedAt,
    required this.schemaVersion,
    required this.sizeBytes,
  });

  /// Row counts per exported table.
  Map<String, int> counts;

  /// `json`.
  String format;

  /// ISO-8601 computation timestamp.
  String generatedAt;

  /// Export schema version.
  int schemaVersion;

  /// Serialized full export size in bytes.
  ///
  /// Minimum value: 0
  int sizeBytes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExportSummaryDto &&
          _deepEquality.equals(other.counts, counts) &&
          other.format == format &&
          other.generatedAt == generatedAt &&
          other.schemaVersion == schemaVersion &&
          other.sizeBytes == sizeBytes;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (counts.hashCode) +
      (format.hashCode) +
      (generatedAt.hashCode) +
      (schemaVersion.hashCode) +
      (sizeBytes.hashCode);

  @override
  String toString() =>
      'ExportSummaryDto[counts=$counts, format=$format, generatedAt=$generatedAt, schemaVersion=$schemaVersion, sizeBytes=$sizeBytes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'counts'] = this.counts;
    json[r'format'] = this.format;
    json[r'generated_at'] = this.generatedAt;
    json[r'schema_version'] = this.schemaVersion;
    json[r'size_bytes'] = this.sizeBytes;
    return json;
  }

  /// Returns a new [ExportSummaryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportSummaryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ExportSummaryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ExportSummaryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ExportSummaryDto(
        counts: mapCastOfType<String, int>(json, r'counts')!,
        format: mapValueOfType<String>(json, r'format')!,
        generatedAt: mapValueOfType<String>(json, r'generated_at')!,
        schemaVersion: mapValueOfType<int>(json, r'schema_version')!,
        sizeBytes: mapValueOfType<int>(json, r'size_bytes')!,
      );
    }
    return null;
  }

  static List<ExportSummaryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ExportSummaryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportSummaryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportSummaryDto> mapFromJson(dynamic json) {
    final map = <String, ExportSummaryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportSummaryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportSummaryDto-objects as value to a dart map
  static Map<String, List<ExportSummaryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ExportSummaryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportSummaryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'counts',
    'format',
    'generated_at',
    'schema_version',
    'size_bytes',
  };
}
