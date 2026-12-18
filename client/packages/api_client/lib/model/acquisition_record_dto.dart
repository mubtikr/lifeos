//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AcquisitionRecordDto {
  /// Returns a new [AcquisitionRecordDto] instance.
  AcquisitionRecordDto({
    this.budgetOk,
    required this.createdAt,
    required this.id,
    required this.queryTopic,
    this.tierResolved,
  });

  /// Budget verdict when present.
  bool? budgetOk;

  /// RFC 3339 creation instant.
  String createdAt;

  /// Primary key.
  String id;

  /// Query topic.
  String queryTopic;

  /// Resolved tier wire string; absent for no-results rows.
  String? tierResolved;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcquisitionRecordDto &&
          other.budgetOk == budgetOk &&
          other.createdAt == createdAt &&
          other.id == id &&
          other.queryTopic == queryTopic &&
          other.tierResolved == tierResolved;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (budgetOk == null ? 0 : budgetOk!.hashCode) +
      (createdAt.hashCode) +
      (id.hashCode) +
      (queryTopic.hashCode) +
      (tierResolved == null ? 0 : tierResolved!.hashCode);

  @override
  String toString() =>
      'AcquisitionRecordDto[budgetOk=$budgetOk, createdAt=$createdAt, id=$id, queryTopic=$queryTopic, tierResolved=$tierResolved]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.budgetOk != null) {
      json[r'budget_ok'] = this.budgetOk;
    } else {
      json[r'budget_ok'] = null;
    }
    json[r'created_at'] = this.createdAt;
    json[r'id'] = this.id;
    json[r'query_topic'] = this.queryTopic;
    if (this.tierResolved != null) {
      json[r'tier_resolved'] = this.tierResolved;
    } else {
      json[r'tier_resolved'] = null;
    }
    return json;
  }

  /// Returns a new [AcquisitionRecordDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AcquisitionRecordDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AcquisitionRecordDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AcquisitionRecordDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AcquisitionRecordDto(
        budgetOk: mapValueOfType<bool>(json, r'budget_ok'),
        createdAt: mapValueOfType<String>(json, r'created_at')!,
        id: mapValueOfType<String>(json, r'id')!,
        queryTopic: mapValueOfType<String>(json, r'query_topic')!,
        tierResolved: mapValueOfType<String>(json, r'tier_resolved'),
      );
    }
    return null;
  }

  static List<AcquisitionRecordDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AcquisitionRecordDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AcquisitionRecordDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AcquisitionRecordDto> mapFromJson(dynamic json) {
    final map = <String, AcquisitionRecordDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AcquisitionRecordDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AcquisitionRecordDto-objects as value to a dart map
  static Map<String, List<AcquisitionRecordDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AcquisitionRecordDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AcquisitionRecordDto.listFromJson(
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
    'id',
    'query_topic',
  };
}
