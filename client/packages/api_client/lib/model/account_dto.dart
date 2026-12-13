//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AccountDto {
  /// Returns a new [AccountDto] instance.
  AccountDto({
    required this.accountType,
    required this.balance,
    required this.currency,
    required this.id,
    required this.name,
  });

  /// cash | bank | credit_card | wallet | investment | business.
  String accountType;

  /// Decimal string balance.
  String balance;

  /// ISO-4217 code.
  String currency;

  /// Primary key.
  String id;

  /// Display name.
  String name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccountDto &&
          other.accountType == accountType &&
          other.balance == balance &&
          other.currency == currency &&
          other.id == id &&
          other.name == name;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountType.hashCode) +
      (balance.hashCode) +
      (currency.hashCode) +
      (id.hashCode) +
      (name.hashCode);

  @override
  String toString() =>
      'AccountDto[accountType=$accountType, balance=$balance, currency=$currency, id=$id, name=$name]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'account_type'] = this.accountType;
    json[r'balance'] = this.balance;
    json[r'currency'] = this.currency;
    json[r'id'] = this.id;
    json[r'name'] = this.name;
    return json;
  }

  /// Returns a new [AccountDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AccountDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "AccountDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "AccountDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return AccountDto(
        accountType: mapValueOfType<String>(json, r'account_type')!,
        balance: mapValueOfType<String>(json, r'balance')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        id: mapValueOfType<String>(json, r'id')!,
        name: mapValueOfType<String>(json, r'name')!,
      );
    }
    return null;
  }

  static List<AccountDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AccountDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AccountDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AccountDto> mapFromJson(dynamic json) {
    final map = <String, AccountDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AccountDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AccountDto-objects as value to a dart map
  static Map<String, List<AccountDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AccountDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AccountDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'account_type',
    'balance',
    'currency',
    'id',
    'name',
  };
}
