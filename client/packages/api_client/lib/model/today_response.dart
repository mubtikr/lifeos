//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TodayResponse {
  /// Returns a new [TodayResponse] instance.
  TodayResponse({
    required this.date,
    required this.eveningClosed,
    this.habits = const [],
    this.highlight,
    this.memoryAnchor,
    this.nextUp = const [],
    this.triage = const [],
  });

  /// Resolved local date (`YYYY-MM-DD`).
  String date;

  /// True once today's Highlight is completed.
  bool eveningClosed;

  /// Habits with today's completion state.
  List<TodayHabitDto> habits;

  /// Today's Highlight, when set.
  TodayHighlightDto? highlight;

  /// Today's Evening Memory Anchor, when set.
  TodayAnchorDto? memoryAnchor;

  /// Upcoming tasks and approved calendar blocks, soonest first.
  List<NextUpDto> nextUp;

  /// Pending triage groups (only non-zero counts are returned).
  List<TriageItemDto> triage;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TodayResponse &&
          other.date == date &&
          other.eveningClosed == eveningClosed &&
          _deepEquality.equals(other.habits, habits) &&
          other.highlight == highlight &&
          other.memoryAnchor == memoryAnchor &&
          _deepEquality.equals(other.nextUp, nextUp) &&
          _deepEquality.equals(other.triage, triage);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (eveningClosed.hashCode) +
      (habits.hashCode) +
      (highlight == null ? 0 : highlight!.hashCode) +
      (memoryAnchor == null ? 0 : memoryAnchor!.hashCode) +
      (nextUp.hashCode) +
      (triage.hashCode);

  @override
  String toString() =>
      'TodayResponse[date=$date, eveningClosed=$eveningClosed, habits=$habits, highlight=$highlight, memoryAnchor=$memoryAnchor, nextUp=$nextUp, triage=$triage]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = this.date;
    json[r'evening_closed'] = this.eveningClosed;
    json[r'habits'] = this.habits;
    if (this.highlight != null) {
      json[r'highlight'] = this.highlight;
    } else {
      json[r'highlight'] = null;
    }
    if (this.memoryAnchor != null) {
      json[r'memory_anchor'] = this.memoryAnchor;
    } else {
      json[r'memory_anchor'] = null;
    }
    json[r'next_up'] = this.nextUp;
    json[r'triage'] = this.triage;
    return json;
  }

  /// Returns a new [TodayResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TodayResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TodayResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TodayResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TodayResponse(
        date: mapValueOfType<String>(json, r'date')!,
        eveningClosed: mapValueOfType<bool>(json, r'evening_closed')!,
        habits: TodayHabitDto.listFromJson(json[r'habits']),
        highlight: TodayHighlightDto.fromJson(json[r'highlight']),
        memoryAnchor: TodayAnchorDto.fromJson(json[r'memory_anchor']),
        nextUp: NextUpDto.listFromJson(json[r'next_up']),
        triage: TriageItemDto.listFromJson(json[r'triage']),
      );
    }
    return null;
  }

  static List<TodayResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TodayResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TodayResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TodayResponse> mapFromJson(dynamic json) {
    final map = <String, TodayResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TodayResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TodayResponse-objects as value to a dart map
  static Map<String, List<TodayResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TodayResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TodayResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'evening_closed',
    'habits',
    'next_up',
    'triage',
  };
}
