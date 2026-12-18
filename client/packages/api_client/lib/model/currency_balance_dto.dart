//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CurrencyBalanceDto {
  /// Returns a new [CurrencyBalanceDto] instance.
  CurrencyBalanceDto({
    required this.balance,
    required this.currency,
  });

  /// Exact summed balance.
  String balance;

  /// ISO-4217 code.
  String currency;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CurrencyBalanceDto &&
          other.balance == balance &&
          other.currency == currency;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (balance.hashCode) + (currency.hashCode);

  @override
  String toString() =>
      'CurrencyBalanceDto[balance=$balance, currency=$currency]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'balance'] = this.balance;
    json[r'currency'] = this.currency;
    return json;
  }

  /// Returns a new [CurrencyBalanceDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CurrencyBalanceDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CurrencyBalanceDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CurrencyBalanceDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CurrencyBalanceDto(
        balance: mapValueOfType<String>(json, r'balance')!,
        currency: mapValueOfType<String>(json, r'currency')!,
      );
    }
    return null;
  }

  static List<CurrencyBalanceDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CurrencyBalanceDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CurrencyBalanceDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CurrencyBalanceDto> mapFromJson(dynamic json) {
    final map = <String, CurrencyBalanceDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CurrencyBalanceDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CurrencyBalanceDto-objects as value to a dart map
  static Map<String, List<CurrencyBalanceDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CurrencyBalanceDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CurrencyBalanceDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'balance',
    'currency',
  };
}
