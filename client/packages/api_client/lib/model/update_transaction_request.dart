//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateTransactionRequest {
  /// Returns a new [UpdateTransactionRequest] instance.
  UpdateTransactionRequest({
    this.counterparty,
    this.intentBucket,
    this.merchant,
    this.note,
    this.primaryCategoryId,
    this.triageStatus,
  });

  /// New counterparty (`null` or empty clears).
  String? counterparty;

  /// New intent bucket (`null` clears).
  String? intentBucket;

  /// New merchant (`null` or empty clears).
  String? merchant;

  /// New note (`null` or empty clears).
  String? note;

  /// New primary category (`null` clears).
  String? primaryCategoryId;

  /// Optional explicit triage status.
  String? triageStatus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateTransactionRequest &&
          other.counterparty == counterparty &&
          other.intentBucket == intentBucket &&
          other.merchant == merchant &&
          other.note == note &&
          other.primaryCategoryId == primaryCategoryId &&
          other.triageStatus == triageStatus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (counterparty == null ? 0 : counterparty!.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (merchant == null ? 0 : merchant!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (primaryCategoryId == null ? 0 : primaryCategoryId!.hashCode) +
      (triageStatus == null ? 0 : triageStatus!.hashCode);

  @override
  String toString() =>
      'UpdateTransactionRequest[counterparty=$counterparty, intentBucket=$intentBucket, merchant=$merchant, note=$note, primaryCategoryId=$primaryCategoryId, triageStatus=$triageStatus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.counterparty != null) {
      json[r'counterparty'] = this.counterparty;
    } else {
      json[r'counterparty'] = null;
    }
    if (this.intentBucket != null) {
      json[r'intent_bucket'] = this.intentBucket;
    } else {
      json[r'intent_bucket'] = null;
    }
    if (this.merchant != null) {
      json[r'merchant'] = this.merchant;
    } else {
      json[r'merchant'] = null;
    }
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
    if (this.triageStatus != null) {
      json[r'triage_status'] = this.triageStatus;
    } else {
      json[r'triage_status'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateTransactionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateTransactionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateTransactionRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateTransactionRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateTransactionRequest(
        counterparty: mapValueOfType<String>(json, r'counterparty'),
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        merchant: mapValueOfType<String>(json, r'merchant'),
        note: mapValueOfType<String>(json, r'note'),
        primaryCategoryId: mapValueOfType<String>(json, r'primary_category_id'),
        triageStatus: mapValueOfType<String>(json, r'triage_status'),
      );
    }
    return null;
  }

  static List<UpdateTransactionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateTransactionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateTransactionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateTransactionRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateTransactionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateTransactionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateTransactionRequest-objects as value to a dart map
  static Map<String, List<UpdateTransactionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateTransactionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateTransactionRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{};
}
