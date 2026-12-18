//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecurringPayResponse {
  /// Returns a new [RecurringPayResponse] instance.
  RecurringPayResponse({
    required this.replayed,
    required this.schedule,
    required this.transaction,
  });

  /// True when the Idempotency-Key had already been used.
  bool replayed;

  /// Updated (or replayed) schedule.
  RecurringScheduleDto schedule;

  /// Created (or replayed) transaction.
  TransactionDto transaction;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringPayResponse &&
          other.replayed == replayed &&
          other.schedule == schedule &&
          other.transaction == transaction;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (replayed.hashCode) + (schedule.hashCode) + (transaction.hashCode);

  @override
  String toString() =>
      'RecurringPayResponse[replayed=$replayed, schedule=$schedule, transaction=$transaction]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'replayed'] = this.replayed;
    json[r'schedule'] = this.schedule;
    json[r'transaction'] = this.transaction;
    return json;
  }

  /// Returns a new [RecurringPayResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecurringPayResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "RecurringPayResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "RecurringPayResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return RecurringPayResponse(
        replayed: mapValueOfType<bool>(json, r'replayed')!,
        schedule: RecurringScheduleDto.fromJson(json[r'schedule'])!,
        transaction: TransactionDto.fromJson(json[r'transaction'])!,
      );
    }
    return null;
  }

  static List<RecurringPayResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecurringPayResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecurringPayResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecurringPayResponse> mapFromJson(dynamic json) {
    final map = <String, RecurringPayResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecurringPayResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecurringPayResponse-objects as value to a dart map
  static Map<String, List<RecurringPayResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecurringPayResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecurringPayResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'replayed',
    'schedule',
    'transaction',
  };
}
