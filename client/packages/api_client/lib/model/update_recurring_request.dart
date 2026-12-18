//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateRecurringRequest {
  /// Returns a new [UpdateRecurringRequest] instance.
  UpdateRecurringRequest({
    this.accountId,
    this.active,
    this.alertLeadHours,
    this.amount,
    this.anchorDate,
    this.cadence,
    this.currency,
    this.nextDueDate,
    this.title,
  });

  /// New linked account.
  String? accountId;

  /// New active flag.
  bool? active;

  /// New alert lead hours.
  int? alertLeadHours;

  /// New amount decimal string.
  String? amount;

  /// New anchor date (`YYYY-MM-DD`).
  String? anchorDate;

  /// New cadence (`weekly`, `monthly`, `custom`).
  String? cadence;

  /// New ISO-4217 code.
  String? currency;

  /// Explicit next due date (`YYYY-MM-DD`).
  String? nextDueDate;

  /// New title.
  String? title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateRecurringRequest &&
          other.accountId == accountId &&
          other.active == active &&
          other.alertLeadHours == alertLeadHours &&
          other.amount == amount &&
          other.anchorDate == anchorDate &&
          other.cadence == cadence &&
          other.currency == currency &&
          other.nextDueDate == nextDueDate &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId == null ? 0 : accountId!.hashCode) +
      (active == null ? 0 : active!.hashCode) +
      (alertLeadHours == null ? 0 : alertLeadHours!.hashCode) +
      (amount == null ? 0 : amount!.hashCode) +
      (anchorDate == null ? 0 : anchorDate!.hashCode) +
      (cadence == null ? 0 : cadence!.hashCode) +
      (currency == null ? 0 : currency!.hashCode) +
      (nextDueDate == null ? 0 : nextDueDate!.hashCode) +
      (title == null ? 0 : title!.hashCode);

  @override
  String toString() =>
      'UpdateRecurringRequest[accountId=$accountId, active=$active, alertLeadHours=$alertLeadHours, amount=$amount, anchorDate=$anchorDate, cadence=$cadence, currency=$currency, nextDueDate=$nextDueDate, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.accountId != null) {
      json[r'account_id'] = this.accountId;
    } else {
      json[r'account_id'] = null;
    }
    if (this.active != null) {
      json[r'active'] = this.active;
    } else {
      json[r'active'] = null;
    }
    if (this.alertLeadHours != null) {
      json[r'alert_lead_hours'] = this.alertLeadHours;
    } else {
      json[r'alert_lead_hours'] = null;
    }
    if (this.amount != null) {
      json[r'amount'] = this.amount;
    } else {
      json[r'amount'] = null;
    }
    if (this.anchorDate != null) {
      json[r'anchor_date'] = this.anchorDate;
    } else {
      json[r'anchor_date'] = null;
    }
    if (this.cadence != null) {
      json[r'cadence'] = this.cadence;
    } else {
      json[r'cadence'] = null;
    }
    if (this.currency != null) {
      json[r'currency'] = this.currency;
    } else {
      json[r'currency'] = null;
    }
    if (this.nextDueDate != null) {
      json[r'next_due_date'] = this.nextDueDate;
    } else {
      json[r'next_due_date'] = null;
    }
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateRecurringRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateRecurringRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateRecurringRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateRecurringRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateRecurringRequest(
        accountId: mapValueOfType<String>(json, r'account_id'),
        active: mapValueOfType<bool>(json, r'active'),
        alertLeadHours: mapValueOfType<int>(json, r'alert_lead_hours'),
        amount: mapValueOfType<String>(json, r'amount'),
        anchorDate: mapValueOfType<String>(json, r'anchor_date'),
        cadence: mapValueOfType<String>(json, r'cadence'),
        currency: mapValueOfType<String>(json, r'currency'),
        nextDueDate: mapValueOfType<String>(json, r'next_due_date'),
        title: mapValueOfType<String>(json, r'title'),
      );
    }
    return null;
  }

  static List<UpdateRecurringRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateRecurringRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateRecurringRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateRecurringRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateRecurringRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateRecurringRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateRecurringRequest-objects as value to a dart map
  static Map<String, List<UpdateRecurringRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateRecurringRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateRecurringRequest.listFromJson(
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
