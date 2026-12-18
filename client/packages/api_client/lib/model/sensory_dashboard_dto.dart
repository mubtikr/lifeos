//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SensoryDashboardDto {
  /// Returns a new [SensoryDashboardDto] instance.
  SensoryDashboardDto({
    this.activeSanctuaryReason,
    this.devices = const [],
    required this.preferences,
    required this.retentionMode,
    required this.streaming,
  });

  /// Active sanctuary zone when muted.
  String? activeSanctuaryReason;

  /// Tenant devices.
  List<SensoryDeviceDto> devices;

  /// Preferences.
  SensoryPreferencesDto preferences;

  /// Retention badge mode.
  String retentionMode;

  /// True when a live mic/glasses node streams.
  bool streaming;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SensoryDashboardDto &&
          other.activeSanctuaryReason == activeSanctuaryReason &&
          _deepEquality.equals(other.devices, devices) &&
          other.preferences == preferences &&
          other.retentionMode == retentionMode &&
          other.streaming == streaming;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (activeSanctuaryReason == null ? 0 : activeSanctuaryReason!.hashCode) +
      (devices.hashCode) +
      (preferences.hashCode) +
      (retentionMode.hashCode) +
      (streaming.hashCode);

  @override
  String toString() =>
      'SensoryDashboardDto[activeSanctuaryReason=$activeSanctuaryReason, devices=$devices, preferences=$preferences, retentionMode=$retentionMode, streaming=$streaming]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.activeSanctuaryReason != null) {
      json[r'active_sanctuary_reason'] = this.activeSanctuaryReason;
    } else {
      json[r'active_sanctuary_reason'] = null;
    }
    json[r'devices'] = this.devices;
    json[r'preferences'] = this.preferences;
    json[r'retention_mode'] = this.retentionMode;
    json[r'streaming'] = this.streaming;
    return json;
  }

  /// Returns a new [SensoryDashboardDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SensoryDashboardDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "SensoryDashboardDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "SensoryDashboardDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return SensoryDashboardDto(
        activeSanctuaryReason:
            mapValueOfType<String>(json, r'active_sanctuary_reason'),
        devices: SensoryDeviceDto.listFromJson(json[r'devices']),
        preferences: SensoryPreferencesDto.fromJson(json[r'preferences'])!,
        retentionMode: mapValueOfType<String>(json, r'retention_mode')!,
        streaming: mapValueOfType<bool>(json, r'streaming')!,
      );
    }
    return null;
  }

  static List<SensoryDashboardDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SensoryDashboardDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SensoryDashboardDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SensoryDashboardDto> mapFromJson(dynamic json) {
    final map = <String, SensoryDashboardDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SensoryDashboardDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SensoryDashboardDto-objects as value to a dart map
  static Map<String, List<SensoryDashboardDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SensoryDashboardDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SensoryDashboardDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'devices',
    'preferences',
    'retention_mode',
    'streaming',
  };
}
