//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExportJobDto {
  /// Returns a new [ExportJobDto] instance.
  ExportJobDto({
    required this.createdAt,
    this.errorCode,
    required this.format,
    this.generatedAt,
    required this.jobId,
    this.payload,
    required this.schemaVersion,
    this.sizeBytes,
    required this.status,
  });

  /// ISO-8601 creation timestamp.
  String createdAt;

  /// Machine-readable failure code, when failed.
  String? errorCode;

  /// `json`.
  String format;

  /// ISO-8601 generation timestamp.
  String? generatedAt;

  /// Job id (pollable at `GET /account/export/{job_id}`).
  String jobId;

  /// Full export document (included once ready).
  Object? payload;

  /// Export schema version.
  int schemaVersion;

  /// Serialized payload size in bytes.
  int? sizeBytes;

  /// `ready`, `queued`, `processing` or `failed`.
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExportJobDto &&
          other.createdAt == createdAt &&
          other.errorCode == errorCode &&
          other.format == format &&
          other.generatedAt == generatedAt &&
          other.jobId == jobId &&
          other.payload == payload &&
          other.schemaVersion == schemaVersion &&
          other.sizeBytes == sizeBytes &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (errorCode == null ? 0 : errorCode!.hashCode) +
      (format.hashCode) +
      (generatedAt == null ? 0 : generatedAt!.hashCode) +
      (jobId.hashCode) +
      (payload == null ? 0 : payload!.hashCode) +
      (schemaVersion.hashCode) +
      (sizeBytes == null ? 0 : sizeBytes!.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'ExportJobDto[createdAt=$createdAt, errorCode=$errorCode, format=$format, generatedAt=$generatedAt, jobId=$jobId, payload=$payload, schemaVersion=$schemaVersion, sizeBytes=$sizeBytes, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt;
    if (this.errorCode != null) {
      json[r'error_code'] = this.errorCode;
    } else {
      json[r'error_code'] = null;
    }
    json[r'format'] = this.format;
    if (this.generatedAt != null) {
      json[r'generated_at'] = this.generatedAt;
    } else {
      json[r'generated_at'] = null;
    }
    json[r'job_id'] = this.jobId;
    if (this.payload != null) {
      json[r'payload'] = this.payload;
    } else {
      json[r'payload'] = null;
    }
    json[r'schema_version'] = this.schemaVersion;
    if (this.sizeBytes != null) {
      json[r'size_bytes'] = this.sizeBytes;
    } else {
      json[r'size_bytes'] = null;
    }
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [ExportJobDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExportJobDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ExportJobDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ExportJobDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ExportJobDto(
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        errorCode: mapValueOfType<String>(json, r'error_code'),
        format: mapValueOfType<String>(json, r'format')!,
        generatedAt: mapValueOfType<String>(json, r'generated_at'),
        jobId: mapValueOfType<String>(json, r'job_id')!,
        payload: mapValueOfType<Object>(json, r'payload'),
        schemaVersion: mapValueOfType<int>(json, r'schema_version')!,
        sizeBytes: mapValueOfType<int>(json, r'size_bytes'),
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<ExportJobDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ExportJobDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExportJobDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExportJobDto> mapFromJson(dynamic json) {
    final map = <String, ExportJobDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExportJobDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExportJobDto-objects as value to a dart map
  static Map<String, List<ExportJobDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ExportJobDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExportJobDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'created_at',
    'format',
    'job_id',
    'schema_version',
    'status',
  };
}
