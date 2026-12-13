//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateAccountRequest {
  /// Returns a new [CreateAccountRequest] instance.
  CreateAccountRequest({
    required this.accountType,
    required this.currency,
    required this.name,
    this.openingBalance,
  });

  /// cash | bank | credit_card | wallet | investment | business.
  String accountType;

  /// ISO-4217 code: EGP, USD, EUR, SAR.
  String currency;

  /// Display name.
  String name;

  /// Optional opening balance as a decimal string (defaults to 0).
  String? openingBalance;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateAccountRequest &&
          other.accountType == accountType &&
          other.currency == currency &&
          other.name == name &&
          other.openingBalance == openingBalance;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountType.hashCode) +
      (currency.hashCode) +
      (name.hashCode) +
      (openingBalance == null ? 0 : openingBalance!.hashCode);

  @override
  String toString() =>
      'CreateAccountRequest[accountType=$accountType, currency=$currency, name=$name, openingBalance=$openingBalance]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'account_type'] = this.accountType;
    json[r'currency'] = this.currency;
    json[r'name'] = this.name;
    if (this.openingBalance != null) {
      json[r'opening_balance'] = this.openingBalance;
    } else {
      json[r'opening_balance'] = null;
    }
    return json;
  }

  /// Returns a new [CreateAccountRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateAccountRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateAccountRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateAccountRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateAccountRequest(
        accountType: mapValueOfType<String>(json, r'account_type')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        name: mapValueOfType<String>(json, r'name')!,
        openingBalance: mapValueOfType<String>(json, r'opening_balance'),
      );
    }
    return null;
  }

  static List<CreateAccountRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateAccountRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateAccountRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateAccountRequest> mapFromJson(dynamic json) {
    final map = <String, CreateAccountRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateAccountRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateAccountRequest-objects as value to a dart map
  static Map<String, List<CreateAccountRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateAccountRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateAccountRequest.listFromJson(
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
    'currency',
    'name',
  };
}
