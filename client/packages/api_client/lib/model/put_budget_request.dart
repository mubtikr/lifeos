//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PutBudgetRequest {
  /// Returns a new [PutBudgetRequest] instance.
  PutBudgetRequest({
    required this.currency,
    required this.monthlyLimit,
  });

  /// ISO-4217 code.
  String currency;

  /// Exact positive decimal monthly limit.
  String monthlyLimit;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PutBudgetRequest &&
          other.currency == currency &&
          other.monthlyLimit == monthlyLimit;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (currency.hashCode) + (monthlyLimit.hashCode);

  @override
  String toString() =>
      'PutBudgetRequest[currency=$currency, monthlyLimit=$monthlyLimit]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'currency'] = this.currency;
    json[r'monthly_limit'] = this.monthlyLimit;
    return json;
  }

  /// Returns a new [PutBudgetRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PutBudgetRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PutBudgetRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PutBudgetRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PutBudgetRequest(
        currency: mapValueOfType<String>(json, r'currency')!,
        monthlyLimit: mapValueOfType<String>(json, r'monthly_limit')!,
      );
    }
    return null;
  }

  static List<PutBudgetRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PutBudgetRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PutBudgetRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PutBudgetRequest> mapFromJson(dynamic json) {
    final map = <String, PutBudgetRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PutBudgetRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PutBudgetRequest-objects as value to a dart map
  static Map<String, List<PutBudgetRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PutBudgetRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PutBudgetRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'currency',
    'monthly_limit',
  };
}
