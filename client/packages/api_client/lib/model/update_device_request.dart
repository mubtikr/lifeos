//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateDeviceRequest {
  /// Returns a new [UpdateDeviceRequest] instance.
  UpdateDeviceRequest({
    this.deviceName,
    this.muteSchedules = const [],
    this.status,
  });

  /// Optional new name.
  String? deviceName;

  /// Optional replacement mute schedules.
  List<MuteScheduleDto>? muteSchedules;

  /// Optional explicit status.
  String? status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateDeviceRequest &&
          other.deviceName == deviceName &&
          _deepEquality.equals(other.muteSchedules, muteSchedules) &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (deviceName == null ? 0 : deviceName!.hashCode) +
      (muteSchedules == null ? 0 : muteSchedules!.hashCode) +
      (status == null ? 0 : status!.hashCode);

  @override
  String toString() =>
      'UpdateDeviceRequest[deviceName=$deviceName, muteSchedules=$muteSchedules, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.deviceName != null) {
      json[r'device_name'] = this.deviceName;
    } else {
      json[r'device_name'] = null;
    }
    if (this.muteSchedules != null) {
      json[r'mute_schedules'] = this.muteSchedules;
    } else {
      json[r'mute_schedules'] = null;
    }
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateDeviceRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateDeviceRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateDeviceRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateDeviceRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateDeviceRequest(
        deviceName: mapValueOfType<String>(json, r'device_name'),
        muteSchedules: MuteScheduleDto.listFromJson(json[r'mute_schedules']),
        status: mapValueOfType<String>(json, r'status'),
      );
    }
    return null;
  }

  static List<UpdateDeviceRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateDeviceRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateDeviceRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateDeviceRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateDeviceRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateDeviceRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateDeviceRequest-objects as value to a dart map
  static Map<String, List<UpdateDeviceRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateDeviceRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateDeviceRequest.listFromJson(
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
