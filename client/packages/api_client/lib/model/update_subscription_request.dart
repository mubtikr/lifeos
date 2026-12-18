//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateSubscriptionRequest {
  /// Returns a new [UpdateSubscriptionRequest] instance.
  UpdateSubscriptionRequest({
    this.active,
    this.billingCycle,
    this.cost,
    this.currency,
    this.nextRenewalDate,
    this.providerName,
  });

  /// `false` cancels the subscription; `true` reactivates it.
  bool? active;

  /// New billing cycle (`weekly`, `monthly`, `quarterly`, `yearly`).
  String? billingCycle;

  /// New per-cycle cost decimal string.
  String? cost;

  /// New ISO-4217 currency code.
  String? currency;

  /// New renewal date `YYYY-MM-DD`; explicit `null` clears it.
  String? nextRenewalDate;

  /// New provider name.
  String? providerName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateSubscriptionRequest &&
          other.active == active &&
          other.billingCycle == billingCycle &&
          other.cost == cost &&
          other.currency == currency &&
          other.nextRenewalDate == nextRenewalDate &&
          other.providerName == providerName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active == null ? 0 : active!.hashCode) +
      (billingCycle == null ? 0 : billingCycle!.hashCode) +
      (cost == null ? 0 : cost!.hashCode) +
      (currency == null ? 0 : currency!.hashCode) +
      (nextRenewalDate == null ? 0 : nextRenewalDate!.hashCode) +
      (providerName == null ? 0 : providerName!.hashCode);

  @override
  String toString() =>
      'UpdateSubscriptionRequest[active=$active, billingCycle=$billingCycle, cost=$cost, currency=$currency, nextRenewalDate=$nextRenewalDate, providerName=$providerName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.active != null) {
      json[r'active'] = this.active;
    } else {
      json[r'active'] = null;
    }
    if (this.billingCycle != null) {
      json[r'billing_cycle'] = this.billingCycle;
    } else {
      json[r'billing_cycle'] = null;
    }
    if (this.cost != null) {
      json[r'cost'] = this.cost;
    } else {
      json[r'cost'] = null;
    }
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
    if (this.providerName != null) {
      json[r'provider_name'] = this.providerName;
    } else {
      json[r'provider_name'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateSubscriptionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateSubscriptionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateSubscriptionRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateSubscriptionRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateSubscriptionRequest(
        active: mapValueOfType<bool>(json, r'active'),
        billingCycle: mapValueOfType<String>(json, r'billing_cycle'),
        cost: mapValueOfType<String>(json, r'cost'),
        currency: mapValueOfType<String>(json, r'currency'),
        nextRenewalDate: mapValueOfType<String>(json, r'next_renewal_date'),
        providerName: mapValueOfType<String>(json, r'provider_name'),
      );
    }
    return null;
  }

  static List<UpdateSubscriptionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateSubscriptionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateSubscriptionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateSubscriptionRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateSubscriptionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateSubscriptionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateSubscriptionRequest-objects as value to a dart map
  static Map<String, List<UpdateSubscriptionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateSubscriptionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateSubscriptionRequest.listFromJson(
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
