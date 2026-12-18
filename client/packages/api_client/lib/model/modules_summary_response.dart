//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ModulesSummaryResponse {
  /// Returns a new [ModulesSummaryResponse] instance.
  ModulesSummaryResponse({
    required this.calendar,
    required this.date,
    required this.deen,
    required this.finance,
    required this.habits,
    required this.knowledge,
    required this.subscriptions,
  });

  /// Calendar module counters.
  CalendarModuleDto calendar;

  /// Resolved local date (`YYYY-MM-DD`).
  String date;

  /// Deen/prayer module counters.
  DeenModuleDto deen;

  /// Finance module counters.
  FinanceModuleDto finance;

  /// Habits module counters.
  HabitsModuleDto habits;

  /// Knowledge module counters.
  KnowledgeModuleDto knowledge;

  /// Subscriptions module counters.
  SubscriptionsModuleDto subscriptions;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModulesSummaryResponse &&
          other.calendar == calendar &&
          other.date == date &&
          other.deen == deen &&
          other.finance == finance &&
          other.habits == habits &&
          other.knowledge == knowledge &&
          other.subscriptions == subscriptions;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (calendar.hashCode) +
      (date.hashCode) +
      (deen.hashCode) +
      (finance.hashCode) +
      (habits.hashCode) +
      (knowledge.hashCode) +
      (subscriptions.hashCode);

  @override
  String toString() =>
      'ModulesSummaryResponse[calendar=$calendar, date=$date, deen=$deen, finance=$finance, habits=$habits, knowledge=$knowledge, subscriptions=$subscriptions]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'calendar'] = this.calendar;
    json[r'date'] = this.date;
    json[r'deen'] = this.deen;
    json[r'finance'] = this.finance;
    json[r'habits'] = this.habits;
    json[r'knowledge'] = this.knowledge;
    json[r'subscriptions'] = this.subscriptions;
    return json;
  }

  /// Returns a new [ModulesSummaryResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ModulesSummaryResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ModulesSummaryResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ModulesSummaryResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ModulesSummaryResponse(
        calendar: CalendarModuleDto.fromJson(json[r'calendar'])!,
        date: mapValueOfType<String>(json, r'date')!,
        deen: DeenModuleDto.fromJson(json[r'deen'])!,
        finance: FinanceModuleDto.fromJson(json[r'finance'])!,
        habits: HabitsModuleDto.fromJson(json[r'habits'])!,
        knowledge: KnowledgeModuleDto.fromJson(json[r'knowledge'])!,
        subscriptions: SubscriptionsModuleDto.fromJson(json[r'subscriptions'])!,
      );
    }
    return null;
  }

  static List<ModulesSummaryResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ModulesSummaryResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ModulesSummaryResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ModulesSummaryResponse> mapFromJson(dynamic json) {
    final map = <String, ModulesSummaryResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ModulesSummaryResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ModulesSummaryResponse-objects as value to a dart map
  static Map<String, List<ModulesSummaryResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ModulesSummaryResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ModulesSummaryResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'calendar',
    'date',
    'deen',
    'finance',
    'habits',
    'knowledge',
    'subscriptions',
  };
}
