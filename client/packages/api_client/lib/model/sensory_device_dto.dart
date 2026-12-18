//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SensoryDeviceDto {
  /// Returns a new [SensoryDeviceDto] instance.
  SensoryDeviceDto({
    required this.createdAt,
    required this.deviceName,
    required this.id,
    required this.modality,
    this.muteSchedules = const [],
    required this.status,
    required this.updatedAt,
  });

  /// Creation instant.
  DateTime createdAt;

  /// Display name.
  String deviceName;

  /// Device id.
  String id;

  /// `mic|glasses|mac_screencapture`.
  String modality;

  /// Per-device mute schedules.
  List<MuteScheduleDto> muteSchedules;

  /// `listening|paused|sanctuary_muted|offline`.
  String status;

  /// Last update instant.
  DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SensoryDeviceDto &&
          other.createdAt == createdAt &&
          other.deviceName == deviceName &&
          other.id == id &&
          other.modality == modality &&
          _deepEquality.equals(other.muteSchedules, muteSchedules) &&
          other.status == status &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (createdAt.hashCode) +
      (deviceName.hashCode) +
      (id.hashCode) +
      (modality.hashCode) +
      (muteSchedules.hashCode) +
      (status.hashCode) +
      (updatedAt.hashCode);

  @override
  String toString() =>
      'SensoryDeviceDto[createdAt=$createdAt, deviceName=$deviceName, id=$id, modality=$modality, muteSchedules=$muteSchedules, status=$status, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'device_name'] = this.deviceName;
    json[r'id'] = this.id;
    json[r'modality'] = this.modality;
    json[r'mute_schedules'] = this.muteSchedules;
    json[r'status'] = this.status;
    json[r'updated_at'] = this.updatedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [SensoryDeviceDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SensoryDeviceDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SensoryDeviceDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SensoryDeviceDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SensoryDeviceDto(
        createdAt: mapDateTime(json, r'created_at', r'')!,
        deviceName: mapValueOfType<String>(json, r'device_name')!,
        id: mapValueOfType<String>(json, r'id')!,
        modality: mapValueOfType<String>(json, r'modality')!,
        muteSchedules: MuteScheduleDto.listFromJson(json[r'mute_schedules']),
        status: mapValueOfType<String>(json, r'status')!,
        updatedAt: mapDateTime(json, r'updated_at', r'')!,
      );
    }
    return null;
  }

  static List<SensoryDeviceDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SensoryDeviceDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SensoryDeviceDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SensoryDeviceDto> mapFromJson(dynamic json) {
    final map = <String, SensoryDeviceDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SensoryDeviceDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SensoryDeviceDto-objects as value to a dart map
  static Map<String, List<SensoryDeviceDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SensoryDeviceDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SensoryDeviceDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'created_at',
    'device_name',
    'id',
    'modality',
    'mute_schedules',
    'status',
    'updated_at',
  };
}
