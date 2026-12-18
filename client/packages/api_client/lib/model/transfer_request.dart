//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TransferRequest {
  /// Returns a new [TransferRequest] instance.
  TransferRequest({
    required this.amount,
    required this.currency,
    required this.fromAccountId,
    this.note,
    this.occurredAt,
    required this.toAccountId,
  });

  /// Exact positive decimal string.
  String amount;

  /// ISO-4217 code (must match both accounts).
  String currency;

  /// Source account.
  String fromAccountId;

  /// Optional note.
  String? note;

  /// Optional RFC 3339 occurrence timestamp.
  String? occurredAt;

  /// Destination account.
  String toAccountId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransferRequest &&
          other.amount == amount &&
          other.currency == currency &&
          other.fromAccountId == fromAccountId &&
          other.note == note &&
          other.occurredAt == occurredAt &&
          other.toAccountId == toAccountId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (amount.hashCode) +
      (currency.hashCode) +
      (fromAccountId.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (occurredAt == null ? 0 : occurredAt!.hashCode) +
      (toAccountId.hashCode);

  @override
  String toString() =>
      'TransferRequest[amount=$amount, currency=$currency, fromAccountId=$fromAccountId, note=$note, occurredAt=$occurredAt, toAccountId=$toAccountId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'amount'] = this.amount;
    json[r'currency'] = this.currency;
    json[r'from_account_id'] = this.fromAccountId;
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
    json[r'to_account_id'] = this.toAccountId;
    return json;
  }

  /// Returns a new [TransferRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TransferRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TransferRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TransferRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TransferRequest(
        amount: mapValueOfType<String>(json, r'amount')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        fromAccountId: mapValueOfType<String>(json, r'from_account_id')!,
        note: mapValueOfType<String>(json, r'note'),
        occurredAt: mapValueOfType<String>(json, r'occurred_at'),
        toAccountId: mapValueOfType<String>(json, r'to_account_id')!,
      );
    }
    return null;
  }

  static List<TransferRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TransferRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TransferRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TransferRequest> mapFromJson(dynamic json) {
    final map = <String, TransferRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TransferRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TransferRequest-objects as value to a dart map
  static Map<String, List<TransferRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TransferRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TransferRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'amount',
    'currency',
    'from_account_id',
    'to_account_id',
  };
}
