//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportJobSummaryDto {
  /// Returns a new [ExportJobSummaryDto] instance.
  ExportJobSummaryDto({
    required this.format,
    required this.generatedAt,
    required this.jobId,
    required this.schemaVersion,
    required this.sizeBytes,
  });

  /// `json`.
  String format;

  /// ISO-8601 generation timestamp.
  String generatedAt;

  /// Export job id.
  String jobId;

  /// Export schema version.
  int schemaVersion;

  /// Serialized payload size in bytes.
  int sizeBytes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExportJobSummaryDto &&
          other.format == format &&
          other.generatedAt == generatedAt &&
          other.jobId == jobId &&
          other.schemaVersion == schemaVersion &&
          other.sizeBytes == sizeBytes;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (format.hashCode) +
      (generatedAt.hashCode) +
      (jobId.hashCode) +
      (schemaVersion.hashCode) +
      (sizeBytes.hashCode);

  @override
  String toString() =>
      'ExportJobSummaryDto[format=$format, generatedAt=$generatedAt, jobId=$jobId, schemaVersion=$schemaVersion, sizeBytes=$sizeBytes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'format'] = this.format;
    json[r'generated_at'] = this.generatedAt;
    json[r'job_id'] = this.jobId;
    json[r'schema_version'] = this.schemaVersion;
    json[r'size_bytes'] = this.sizeBytes;
    return json;
  }

  /// Returns a new [ExportJobSummaryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportJobSummaryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ExportJobSummaryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ExportJobSummaryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ExportJobSummaryDto(
        format: mapValueOfType<String>(json, r'format')!,
        generatedAt: mapValueOfType<String>(json, r'generated_at')!,
        jobId: mapValueOfType<String>(json, r'job_id')!,
        schemaVersion: mapValueOfType<int>(json, r'schema_version')!,
        sizeBytes: mapValueOfType<int>(json, r'size_bytes')!,
      );
    }
    return null;
  }

  static List<ExportJobSummaryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ExportJobSummaryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportJobSummaryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportJobSummaryDto> mapFromJson(dynamic json) {
    final map = <String, ExportJobSummaryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportJobSummaryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportJobSummaryDto-objects as value to a dart map
  static Map<String, List<ExportJobSummaryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ExportJobSummaryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportJobSummaryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'format',
    'generated_at',
    'job_id',
    'schema_version',
    'size_bytes',
  };
}
