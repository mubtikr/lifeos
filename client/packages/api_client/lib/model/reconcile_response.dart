//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReconcileResponse {
  /// Returns a new [ReconcileResponse] instance.
  ReconcileResponse({
    required this.account,
    this.adjustment,
    required this.replayed,
  });

  /// Account after reconciliation.
  AccountDto account;

  /// Created (or replayed) adjustment transaction; absent for a zero delta.
  TransactionDto? adjustment;

  /// True when the Idempotency-Key had already been used.
  bool replayed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReconcileResponse &&
          other.account == account &&
          other.adjustment == adjustment &&
          other.replayed == replayed;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (account.hashCode) +
      (adjustment == null ? 0 : adjustment!.hashCode) +
      (replayed.hashCode);

  @override
  String toString() =>
      'ReconcileResponse[account=$account, adjustment=$adjustment, replayed=$replayed]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'account'] = this.account;
    if (this.adjustment != null) {
      json[r'adjustment'] = this.adjustment;
    } else {
      json[r'adjustment'] = null;
    }
    json[r'replayed'] = this.replayed;
    return json;
  }

  /// Returns a new [ReconcileResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReconcileResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ReconcileResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ReconcileResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ReconcileResponse(
        account: AccountDto.fromJson(json[r'account'])!,
        adjustment: TransactionDto.fromJson(json[r'adjustment']),
        replayed: mapValueOfType<bool>(json, r'replayed')!,
      );
    }
    return null;
  }

  static List<ReconcileResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ReconcileResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReconcileResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReconcileResponse> mapFromJson(dynamic json) {
    final map = <String, ReconcileResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReconcileResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReconcileResponse-objects as value to a dart map
  static Map<String, List<ReconcileResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ReconcileResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReconcileResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'account',
    'replayed',
  };
}
