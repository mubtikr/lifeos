//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TriageConfirmItemDto {
  /// Returns a new [TriageConfirmItemDto] instance.
  TriageConfirmItemDto({
    required this.intentBucket,
    this.note,
    this.primaryCategoryId,
    required this.transactionId,
  });

  /// Confirmed intent bucket wire value.
  String intentBucket;

  /// Optional note update.
  String? note;

  /// Optional primary category.
  String? primaryCategoryId;

  /// Target transaction.
  String transactionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TriageConfirmItemDto &&
          other.intentBucket == intentBucket &&
          other.note == note &&
          other.primaryCategoryId == primaryCategoryId &&
          other.transactionId == transactionId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (intentBucket.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (transactionId.hashCode);

  @override
  String toString() =>
      'TriageConfirmItemDto[intentBucket=$intentBucket, note=$note, primaryCategoryId=$primaryCategoryId, transactionId=$transactionId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'intent_bucket'] = this.intentBucket;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.primaryCategoryId != null) {
      json[r'primary_category_id'] = this.primaryCategoryId;
    } else {
      json[r'primary_category_id'] = null;
    }
    json[r'transaction_id'] = this.transactionId;
    return json;
  }

  /// Returns a new [TriageConfirmItemDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TriageConfirmItemDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TriageConfirmItemDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TriageConfirmItemDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TriageConfirmItemDto(
        intentBucket: mapValueOfType<String>(json, r'intent_bucket')!,
        note: mapValueOfType<String>(json, r'note'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        transactionId: mapValueOfType<String>(json, r'transaction_id')!,
      );
    }
    return null;
  }

  static List<TriageConfirmItemDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TriageConfirmItemDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TriageConfirmItemDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TriageConfirmItemDto> mapFromJson(dynamic json) {
    final map = <String, TriageConfirmItemDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TriageConfirmItemDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TriageConfirmItemDto-objects as value to a dart map
  static Map<String, List<TriageConfirmItemDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TriageConfirmItemDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TriageConfirmItemDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'intent_bucket',
    'transaction_id',
  };
}
