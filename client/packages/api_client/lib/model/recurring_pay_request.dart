//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecurringPayRequest {
  /// Returns a new [RecurringPayRequest] instance.
  RecurringPayRequest({
    this.accountId,
    this.amount,
    this.note,
    this.occurredAt,
  });

  /// Optional account override.
  String? accountId;

  /// Optional amount override.
  String? amount;

  /// Optional note copied onto the transaction.
  String? note;

  /// Optional RFC 3339 occurrence timestamp.
  String? occurredAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringPayRequest &&
          other.accountId == accountId &&
          other.amount == amount &&
          other.note == note &&
          other.occurredAt == occurredAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId == null ? 0 : accountId!.hashCode) +
      (amount == null ? 0 : amount!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (occurredAt == null ? 0 : occurredAt!.hashCode);

  @override
  String toString() =>
      'RecurringPayRequest[accountId=$accountId, amount=$amount, note=$note, occurredAt=$occurredAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.accountId != null) {
      json[r'account_id'] = this.accountId;
    } else {
      json[r'account_id'] = null;
    }
    if (this.amount != null) {
      json[r'amount'] = this.amount;
    } else {
      json[r'amount'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.occurredAt != null) {
      json[r'occurred_at'] = this.occurredAt;
    } else {
      json[r'occurred_at'] = null;
    }
    return json;
  }

  /// Returns a new [RecurringPayRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecurringPayRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RecurringPayRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RecurringPayRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RecurringPayRequest(
        accountId: mapValueOfType<String>(json, r'account_id'),
        amount: mapValueOfType<String>(json, r'amount'),
        note: mapValueOfType<String>(json, r'note'),
        occurredAt: mapValueOfType<String>(json, r'occurred_at'),
      );
    }
    return null;
  }

  static List<RecurringPayRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecurringPayRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecurringPayRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecurringPayRequest> mapFromJson(dynamic json) {
    final map = <String, RecurringPayRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecurringPayRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecurringPayRequest-objects as value to a dart map
  static Map<String, List<RecurringPayRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecurringPayRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecurringPayRequest.listFromJson(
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
