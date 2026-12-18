//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LinkExpenseRequest {
  /// Returns a new [LinkExpenseRequest] instance.
  LinkExpenseRequest({
    this.expenseType,
    required this.transactionId,
  });

  /// Optional explicit expense type; auto-classified when omitted.
  String? expenseType;

  /// Transaction to link.
  String transactionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LinkExpenseRequest &&
          other.expenseType == expenseType &&
          other.transactionId == transactionId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (expenseType == null ? 0 : expenseType!.hashCode) +
      (transactionId.hashCode);

  @override
  String toString() =>
      'LinkExpenseRequest[expenseType=$expenseType, transactionId=$transactionId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.expenseType != null) {
      json[r'expense_type'] = this.expenseType;
    } else {
      json[r'expense_type'] = null;
    }
    json[r'transaction_id'] = this.transactionId;
    return json;
  }

  /// Returns a new [LinkExpenseRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LinkExpenseRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LinkExpenseRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LinkExpenseRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LinkExpenseRequest(
        expenseType: mapValueOfType<String>(json, r'expense_type'),
        transactionId: mapValueOfType<String>(json, r'transaction_id')!,
      );
    }
    return null;
  }

  static List<LinkExpenseRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LinkExpenseRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LinkExpenseRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LinkExpenseRequest> mapFromJson(dynamic json) {
    final map = <String, LinkExpenseRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LinkExpenseRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LinkExpenseRequest-objects as value to a dart map
  static Map<String, List<LinkExpenseRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LinkExpenseRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LinkExpenseRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'transaction_id',
  };
}
