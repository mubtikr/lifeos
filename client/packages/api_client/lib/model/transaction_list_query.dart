//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TransactionListQuery {
  /// Returns a new [TransactionListQuery] instance.
  TransactionListQuery({
    this.accountId,
    this.categoryId,
    this.cursor,
    this.direction,
    this.from,
    this.intentBucket,
    this.limit,
    this.q,
    this.to,
    this.triageStatus,
  });

  /// Restrict to one account.
  String? accountId;

  /// Restrict to one primary category.
  String? categoryId;

  /// Opaque keyset cursor returned as `next_cursor`.
  String? cursor;

  /// Restrict to one direction (`debit` / `credit`).
  String? direction;

  /// Inclusive lower bound date (`YYYY-MM-DD`, UTC).
  String? from;

  /// Restrict to one intent bucket.
  String? intentBucket;

  /// Page size (default 50, max 200).
  String? limit;

  /// Search across merchant, counterparty, note and amount (Arabic-folded).
  String? q;

  /// Inclusive upper bound date (`YYYY-MM-DD`, UTC).
  String? to;

  /// Restrict to one triage status.
  String? triageStatus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionListQuery &&
          other.accountId == accountId &&
          other.categoryId == categoryId &&
          other.cursor == cursor &&
          other.direction == direction &&
          other.from == from &&
          other.intentBucket == intentBucket &&
          other.limit == limit &&
          other.q == q &&
          other.to == to &&
          other.triageStatus == triageStatus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId == null ? 0 : accountId!.hashCode) +
      (categoryId == null ? 0 : categoryId!.hashCode) +
      (cursor == null ? 0 : cursor!.hashCode) +
      (direction == null ? 0 : direction!.hashCode) +
      (from == null ? 0 : from!.hashCode) +
      (intentBucket == null ? 0 : intentBucket!.hashCode) +
      (limit == null ? 0 : limit!.hashCode) +
      (q == null ? 0 : q!.hashCode) +
      (to == null ? 0 : to!.hashCode) +
      (triageStatus == null ? 0 : triageStatus!.hashCode);

  @override
  String toString() =>
      'TransactionListQuery[accountId=$accountId, categoryId=$categoryId, cursor=$cursor, direction=$direction, from=$from, intentBucket=$intentBucket, limit=$limit, q=$q, to=$to, triageStatus=$triageStatus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.accountId != null) {
      json[r'account_id'] = this.accountId;
    } else {
      json[r'account_id'] = null;
    }
    if (this.categoryId != null) {
      json[r'category_id'] = this.categoryId;
    } else {
      json[r'category_id'] = null;
    }
    if (this.cursor != null) {
      json[r'cursor'] = this.cursor;
    } else {
      json[r'cursor'] = null;
    }
    if (this.direction != null) {
      json[r'direction'] = this.direction;
    } else {
      json[r'direction'] = null;
    }
    if (this.from != null) {
      json[r'from'] = this.from;
    } else {
      json[r'from'] = null;
    }
    if (this.intentBucket != null) {
      json[r'intent_bucket'] = this.intentBucket;
    } else {
      json[r'intent_bucket'] = null;
    }
    if (this.limit != null) {
      json[r'limit'] = this.limit;
    } else {
      json[r'limit'] = null;
    }
    if (this.q != null) {
      json[r'q'] = this.q;
    } else {
      json[r'q'] = null;
    }
    if (this.to != null) {
      json[r'to'] = this.to;
    } else {
      json[r'to'] = null;
    }
    if (this.triageStatus != null) {
      json[r'triage_status'] = this.triageStatus;
    } else {
      json[r'triage_status'] = null;
    }
    return json;
  }

  /// Returns a new [TransactionListQuery] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TransactionListQuery? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TransactionListQuery[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TransactionListQuery[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TransactionListQuery(
        accountId: mapValueOfType<String>(json, r'account_id'),
        categoryId: mapValueOfType<String>(json, r'category_id'),
        cursor: mapValueOfType<String>(json, r'cursor'),
        direction: mapValueOfType<String>(json, r'direction'),
        from: mapValueOfType<String>(json, r'from'),
        intentBucket: mapValueOfType<String>(json, r'intent_bucket'),
        limit: mapValueOfType<String>(json, r'limit'),
        q: mapValueOfType<String>(json, r'q'),
        to: mapValueOfType<String>(json, r'to'),
        triageStatus: mapValueOfType<String>(json, r'triage_status'),
      );
    }
    return null;
  }

  static List<TransactionListQuery> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TransactionListQuery>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TransactionListQuery.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TransactionListQuery> mapFromJson(dynamic json) {
    final map = <String, TransactionListQuery>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TransactionListQuery.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TransactionListQuery-objects as value to a dart map
  static Map<String, List<TransactionListQuery>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TransactionListQuery>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TransactionListQuery.listFromJson(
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
