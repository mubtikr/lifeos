//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateRecurringRequest {
  /// Returns a new [CreateRecurringRequest] instance.
  CreateRecurringRequest({
    this.accountId,
    this.alertLeadHours,
    required this.amount,
    required this.anchorDate,
    required this.cadence,
    required this.currency,
    required this.direction,
    required this.title,
  });

  /// Optional linked account.
  String? accountId;

  /// Pre-charge alert lead in hours (defaults to 72).
  int? alertLeadHours;

  /// Decimal string amount.
  String amount;

  /// Anchor date, `YYYY-MM-DD`.
  String anchorDate;

  /// `weekly`, `monthly` or `custom`.
  String cadence;

  /// ISO-4217 code.
  String currency;

  /// `income` or `bill`.
  String direction;

  /// Display title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateRecurringRequest &&
          other.accountId == accountId &&
          other.alertLeadHours == alertLeadHours &&
          other.amount == amount &&
          other.anchorDate == anchorDate &&
          other.cadence == cadence &&
          other.currency == currency &&
          other.direction == direction &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId == null ? 0 : accountId!.hashCode) +
      (alertLeadHours == null ? 0 : alertLeadHours!.hashCode) +
      (amount.hashCode) +
      (anchorDate.hashCode) +
      (cadence.hashCode) +
      (currency.hashCode) +
      (direction.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'CreateRecurringRequest[accountId=$accountId, alertLeadHours=$alertLeadHours, amount=$amount, anchorDate=$anchorDate, cadence=$cadence, currency=$currency, direction=$direction, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.accountId != null) {
      json[r'account_id'] = this.accountId;
    } else {
      json[r'account_id'] = null;
    }
    if (this.alertLeadHours != null) {
      json[r'alert_lead_hours'] = this.alertLeadHours;
    } else {
      json[r'alert_lead_hours'] = null;
    }
    json[r'amount'] = this.amount;
    json[r'anchor_date'] = this.anchorDate;
    json[r'cadence'] = this.cadence;
    json[r'currency'] = this.currency;
    json[r'direction'] = this.direction;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [CreateRecurringRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateRecurringRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateRecurringRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateRecurringRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateRecurringRequest(
        accountId: mapValueOfType<String>(json, r'account_id'),
        alertLeadHours: mapValueOfType<int>(json, r'alert_lead_hours'),
        amount: mapValueOfType<String>(json, r'amount')!,
        anchorDate: mapValueOfType<String>(json, r'anchor_date')!,
        cadence: mapValueOfType<String>(json, r'cadence')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        direction: mapValueOfType<String>(json, r'direction')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<CreateRecurringRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateRecurringRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateRecurringRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateRecurringRequest> mapFromJson(dynamic json) {
    final map = <String, CreateRecurringRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateRecurringRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateRecurringRequest-objects as value to a dart map
  static Map<String, List<CreateRecurringRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateRecurringRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateRecurringRequest.listFromJson(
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
    'anchor_date',
    'cadence',
    'currency',
    'direction',
    'title',
  };
}
