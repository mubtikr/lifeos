//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DeviceListItem {
  /// Returns a new [DeviceListItem] instance.
  DeviceListItem({
    required this.deviceId,
    this.deviceName,
    required this.isCurrent,
    this.lastSeenAt,
    required this.platform,
    this.revokedAt,
  });

  /// Device id.
  String deviceId;

  /// Display name captured at pairing/registration time.
  String? deviceName;

  /// True when the request's `X-Device-Id` header matches this device.
  bool isCurrent;

  /// Last time the device was seen (ISO-8601), when known.
  String? lastSeenAt;

  /// `ios`, `macos`, `android` or `windows`.
  String platform;

  /// ISO-8601 revocation time; absent while the device is live.
  String? revokedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceListItem &&
          other.deviceId == deviceId &&
          other.deviceName == deviceName &&
          other.isCurrent == isCurrent &&
          other.lastSeenAt == lastSeenAt &&
          other.platform == platform &&
          other.revokedAt == revokedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (deviceId.hashCode) +
      (deviceName == null ? 0 : deviceName!.hashCode) +
      (isCurrent.hashCode) +
      (lastSeenAt == null ? 0 : lastSeenAt!.hashCode) +
      (platform.hashCode) +
      (revokedAt == null ? 0 : revokedAt!.hashCode);

  @override
  String toString() =>
      'DeviceListItem[deviceId=$deviceId, deviceName=$deviceName, isCurrent=$isCurrent, lastSeenAt=$lastSeenAt, platform=$platform, revokedAt=$revokedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'device_id'] = this.deviceId;
    if (this.deviceName != null) {
      json[r'device_name'] = this.deviceName;
    } else {
      json[r'device_name'] = null;
    }
    json[r'is_current'] = this.isCurrent;
    if (this.lastSeenAt != null) {
      json[r'last_seen_at'] = this.lastSeenAt;
    } else {
      json[r'last_seen_at'] = null;
    }
    json[r'platform'] = this.platform;
    if (this.revokedAt != null) {
      json[r'revoked_at'] = this.revokedAt;
    } else {
      json[r'revoked_at'] = null;
    }
    return json;
  }

  /// Returns a new [DeviceListItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DeviceListItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DeviceListItem[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DeviceListItem[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DeviceListItem(
        deviceId: mapValueOfType<String>(json, r'device_id')!,
        deviceName: mapValueOfType<String>(json, r'device_name'),
        isCurrent: mapValueOfType<bool>(json, r'is_current')!,
        lastSeenAt: mapValueOfType<String>(json, r'last_seen_at'),
        platform: mapValueOfType<String>(json, r'platform')!,
        revokedAt: mapValueOfType<String>(json, r'revoked_at'),
      );
    }
    return null;
  }

  static List<DeviceListItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DeviceListItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DeviceListItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DeviceListItem> mapFromJson(dynamic json) {
    final map = <String, DeviceListItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DeviceListItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DeviceListItem-objects as value to a dart map
  static Map<String, List<DeviceListItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DeviceListItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DeviceListItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'device_id',
    'is_current',
    'platform',
  };
}
