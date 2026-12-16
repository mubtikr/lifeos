//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegisterSubscriptionRequest {
  /// Returns a new [RegisterSubscriptionRequest] instance.
  RegisterSubscriptionRequest({
    required this.billingCycle,
    required this.cost,
    this.currency,
    this.nextRenewalDate,
    required this.providerName,
  });

  /// `weekly`, `monthly`, `quarterly` or `yearly`.
  String billingCycle;

  /// Per-cycle cost decimal string.
  String cost;

  /// ISO-4217 code; defaults to `EGP`.
  String? currency;

  /// Next renewal date `YYYY-MM-DD`.
  String? nextRenewalDate;

  /// Provider name (e.g. `almentor.net`).
  String providerName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegisterSubscriptionRequest &&
          other.billingCycle == billingCycle &&
          other.cost == cost &&
          other.currency == currency &&
          other.nextRenewalDate == nextRenewalDate &&
          other.providerName == providerName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (billingCycle.hashCode) +
      (cost.hashCode) +
      (currency == null ? 0 : currency!.hashCode) +
      (nextRenewalDate == null ? 0 : nextRenewalDate!.hashCode) +
      (providerName.hashCode);

  @override
  String toString() =>
      'RegisterSubscriptionRequest[billingCycle=$billingCycle, cost=$cost, currency=$currency, nextRenewalDate=$nextRenewalDate, providerName=$providerName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'billing_cycle'] = this.billingCycle;
    json[r'cost'] = this.cost;
    if (this.currency != null) {
      json[r'currency'] = this.currency;
    } else {
      json[r'currency'] = null;
    }
    if (this.nextRenewalDate != null) {
      json[r'next_renewal_date'] = this.nextRenewalDate;
    } else {
      json[r'next_renewal_date'] = null;
    }
    json[r'provider_name'] = this.providerName;
    return json;
  }

  /// Returns a new [RegisterSubscriptionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegisterSubscriptionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RegisterSubscriptionRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RegisterSubscriptionRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RegisterSubscriptionRequest(
        billingCycle: mapValueOfType<String>(json, r'billing_cycle')!,
        cost: mapValueOfType<String>(json, r'cost')!,
        currency: mapValueOfType<String>(json, r'currency'),
        nextRenewalDate: mapValueOfType<String>(json, r'next_renewal_date'),
        providerName: mapValueOfType<String>(json, r'provider_name')!,
      );
    }
    return null;
  }

  static List<RegisterSubscriptionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RegisterSubscriptionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegisterSubscriptionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegisterSubscriptionRequest> mapFromJson(dynamic json) {
    final map = <String, RegisterSubscriptionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegisterSubscriptionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegisterSubscriptionRequest-objects as value to a dart map
  static Map<String, List<RegisterSubscriptionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RegisterSubscriptionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegisterSubscriptionRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'billing_cycle',
    'cost',
    'provider_name',
  };
}
