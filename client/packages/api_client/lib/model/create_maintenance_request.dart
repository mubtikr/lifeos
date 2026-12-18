//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateMaintenanceRequest {
  /// Returns a new [CreateMaintenanceRequest] instance.
  CreateMaintenanceRequest({
    this.intervalDays,
    this.intervalKm,
    this.nextDueDate,
    required this.taskName,
  });

  /// Time interval in days.
  int? intervalDays;

  /// Distance interval in km.
  int? intervalKm;

  /// Explicit next due date.
  DateTime? nextDueDate;

  /// Task name (oil change, license renewal, ...).
  String taskName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateMaintenanceRequest &&
          other.intervalDays == intervalDays &&
          other.intervalKm == intervalKm &&
          other.nextDueDate == nextDueDate &&
          other.taskName == taskName;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (intervalDays == null ? 0 : intervalDays!.hashCode) +
      (intervalKm == null ? 0 : intervalKm!.hashCode) +
      (nextDueDate == null ? 0 : nextDueDate!.hashCode) +
      (taskName.hashCode);

  @override
  String toString() =>
      'CreateMaintenanceRequest[intervalDays=$intervalDays, intervalKm=$intervalKm, nextDueDate=$nextDueDate, taskName=$taskName]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.intervalDays != null) {
      json[r'interval_days'] = this.intervalDays;
    } else {
      json[r'interval_days'] = null;
    }
    if (this.intervalKm != null) {
      json[r'interval_km'] = this.intervalKm;
    } else {
      json[r'interval_km'] = null;
    }
    if (this.nextDueDate != null) {
      json[r'next_due_date'] = _dateFormatter.format(this.nextDueDate!.toUtc());
    } else {
      json[r'next_due_date'] = null;
    }
    json[r'task_name'] = this.taskName;
    return json;
  }

  /// Returns a new [CreateMaintenanceRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateMaintenanceRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CreateMaintenanceRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CreateMaintenanceRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CreateMaintenanceRequest(
        intervalDays: mapValueOfType<int>(json, r'interval_days'),
        intervalKm: mapValueOfType<int>(json, r'interval_km'),
        nextDueDate: mapDateTime(json, r'next_due_date', r''),
        taskName: mapValueOfType<String>(json, r'task_name')!,
      );
    }
    return null;
  }

  static List<CreateMaintenanceRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateMaintenanceRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateMaintenanceRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateMaintenanceRequest> mapFromJson(dynamic json) {
    final map = <String, CreateMaintenanceRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateMaintenanceRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateMaintenanceRequest-objects as value to a dart map
  static Map<String, List<CreateMaintenanceRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateMaintenanceRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateMaintenanceRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'task_name',
  };
}
