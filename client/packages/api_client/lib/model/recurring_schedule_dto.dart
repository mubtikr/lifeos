//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecurringScheduleDto {
  /// Returns a new [RecurringScheduleDto] instance.
  RecurringScheduleDto({
    this.accountId,
    required this.active,
    required this.alertLeadHours,
    required this.amount,
    required this.anchorDate,
    required this.cadence,
    required this.currency,
    required this.direction,
    required this.id,
    required this.nextDueDate,
    required this.title,
  });

  /// Optional linked account.
  String? accountId;

  /// Active flag.
  bool active;

  /// Pre-charge alert lead in hours.
  int alertLeadHours;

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

  /// Primary key.
  String id;

  /// Next occurrence, `YYYY-MM-DD`.
  String nextDueDate;

  /// Display title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringScheduleDto &&
          other.accountId == accountId &&
          other.active == active &&
          other.alertLeadHours == alertLeadHours &&
          other.amount == amount &&
          other.anchorDate == anchorDate &&
          other.cadence == cadence &&
          other.currency == currency &&
          other.direction == direction &&
          other.id == id &&
          other.nextDueDate == nextDueDate &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (accountId == null ? 0 : accountId!.hashCode) +
      (active.hashCode) +
      (alertLeadHours.hashCode) +
      (amount.hashCode) +
      (anchorDate.hashCode) +
      (cadence.hashCode) +
      (currency.hashCode) +
      (direction.hashCode) +
      (id.hashCode) +
      (nextDueDate.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'RecurringScheduleDto[accountId=$accountId, active=$active, alertLeadHours=$alertLeadHours, amount=$amount, anchorDate=$anchorDate, cadence=$cadence, currency=$currency, direction=$direction, id=$id, nextDueDate=$nextDueDate, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.accountId != null) {
      json[r'account_id'] = this.accountId;
    } else {
      json[r'account_id'] = null;
    }
    json[r'active'] = this.active;
    json[r'alert_lead_hours'] = this.alertLeadHours;
    json[r'amount'] = this.amount;
    json[r'anchor_date'] = this.anchorDate;
    json[r'cadence'] = this.cadence;
    json[r'currency'] = this.currency;
    json[r'direction'] = this.direction;
    json[r'id'] = this.id;
    json[r'next_due_date'] = this.nextDueDate;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [RecurringScheduleDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecurringScheduleDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RecurringScheduleDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RecurringScheduleDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RecurringScheduleDto(
        accountId: mapValueOfType<String>(json, r'account_id'),
        active: mapValueOfType<bool>(json, r'active')!,
        alertLeadHours: mapValueOfType<int>(json, r'alert_lead_hours')!,
        amount: mapValueOfType<String>(json, r'amount')!,
        anchorDate: mapValueOfType<String>(json, r'anchor_date')!,
        cadence: mapValueOfType<String>(json, r'cadence')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        direction: mapValueOfType<String>(json, r'direction')!,
        id: mapValueOfType<String>(json, r'id')!,
        nextDueDate: mapValueOfType<String>(json, r'next_due_date')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<RecurringScheduleDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecurringScheduleDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecurringScheduleDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecurringScheduleDto> mapFromJson(dynamic json) {
    final map = <String, RecurringScheduleDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecurringScheduleDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecurringScheduleDto-objects as value to a dart map
  static Map<String, List<RecurringScheduleDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecurringScheduleDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecurringScheduleDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'active',
    'alert_lead_hours',
    'amount',
    'anchor_date',
    'cadence',
    'currency',
    'direction',
    'id',
    'next_due_date',
    'title',
  };
}
