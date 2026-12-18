//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MaintenanceDueDto {
  /// Returns a new [MaintenanceDueDto] instance.
  MaintenanceDueDto({
    required this.assetLabel,
    this.dueDate,
    required this.schedule,
  });

  /// Asset display label.
  String assetLabel;

  /// Due date.
  DateTime? dueDate;

  /// Schedule row.
  MaintenanceDto schedule;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MaintenanceDueDto &&
          other.assetLabel == assetLabel &&
          other.dueDate == dueDate &&
          other.schedule == schedule;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (assetLabel.hashCode) +
      (dueDate == null ? 0 : dueDate!.hashCode) +
      (schedule.hashCode);

  @override
  String toString() =>
      'MaintenanceDueDto[assetLabel=$assetLabel, dueDate=$dueDate, schedule=$schedule]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'asset_label'] = this.assetLabel;
    if (this.dueDate != null) {
      json[r'due_date'] = _dateFormatter.format(this.dueDate!.toUtc());
    } else {
      json[r'due_date'] = null;
    }
    json[r'schedule'] = this.schedule;
    return json;
  }

  /// Returns a new [MaintenanceDueDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MaintenanceDueDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MaintenanceDueDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MaintenanceDueDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MaintenanceDueDto(
        assetLabel: mapValueOfType<String>(json, r'asset_label')!,
        dueDate: mapDateTime(json, r'due_date', r''),
        schedule: MaintenanceDto.fromJson(json[r'schedule'])!,
      );
    }
    return null;
  }

  static List<MaintenanceDueDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MaintenanceDueDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MaintenanceDueDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MaintenanceDueDto> mapFromJson(dynamic json) {
    final map = <String, MaintenanceDueDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MaintenanceDueDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MaintenanceDueDto-objects as value to a dart map
  static Map<String, List<MaintenanceDueDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MaintenanceDueDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MaintenanceDueDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'asset_label',
    'schedule',
  };
}
