//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubjectiveReadinessRequest {
  /// Returns a new [SubjectiveReadinessRequest] instance.
  SubjectiveReadinessRequest({
    this.date,
    this.sleepHours,
    required this.subjective,
  });

  /// Calendar day (`YYYY-MM-DD`); defaults to local today when omitted.
  String? date;

  /// Optional manual sleep hours (zero-wearable path).
  double? sleepHours;

  /// Morning Subjective Energy Slider (1–5).
  ///
  /// Minimum value: 0
  int subjective;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubjectiveReadinessRequest &&
          other.date == date &&
          other.sleepHours == sleepHours &&
          other.subjective == subjective;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date == null ? 0 : date!.hashCode) +
      (sleepHours == null ? 0 : sleepHours!.hashCode) +
      (subjective.hashCode);

  @override
  String toString() =>
      'SubjectiveReadinessRequest[date=$date, sleepHours=$sleepHours, subjective=$subjective]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.date != null) {
      json[r'date'] = this.date;
    } else {
      json[r'date'] = null;
    }
    if (this.sleepHours != null) {
      json[r'sleep_hours'] = this.sleepHours;
    } else {
      json[r'sleep_hours'] = null;
    }
    json[r'subjective'] = this.subjective;
    return json;
  }

  /// Returns a new [SubjectiveReadinessRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubjectiveReadinessRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SubjectiveReadinessRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SubjectiveReadinessRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SubjectiveReadinessRequest(
        date: mapValueOfType<String>(json, r'date'),
        sleepHours: mapValueOfType<double>(json, r'sleep_hours'),
        subjective: mapValueOfType<int>(json, r'subjective')!,
      );
    }
    return null;
  }

  static List<SubjectiveReadinessRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SubjectiveReadinessRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubjectiveReadinessRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubjectiveReadinessRequest> mapFromJson(dynamic json) {
    final map = <String, SubjectiveReadinessRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubjectiveReadinessRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubjectiveReadinessRequest-objects as value to a dart map
  static Map<String, List<SubjectiveReadinessRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SubjectiveReadinessRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubjectiveReadinessRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'subjective',
  };
}
