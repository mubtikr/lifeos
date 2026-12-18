//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PreferencesDto {
  /// Returns a new [PreferencesDto] instance.
  PreferencesDto({
    this.graceMode,
    this.locale,
    required this.notifications,
    required this.themeMode,
  });

  /// Optional synced grace-mode payload.
  Object? graceMode;

  /// Locale tag.
  String? locale;

  /// Notification preferences object.
  Object notifications;

  /// `system`, `light` or `dark`.
  String themeMode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PreferencesDto &&
          other.graceMode == graceMode &&
          other.locale == locale &&
          other.notifications == notifications &&
          other.themeMode == themeMode;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (graceMode == null ? 0 : graceMode!.hashCode) +
      (locale == null ? 0 : locale!.hashCode) +
      (notifications.hashCode) +
      (themeMode.hashCode);

  @override
  String toString() =>
      'PreferencesDto[graceMode=$graceMode, locale=$locale, notifications=$notifications, themeMode=$themeMode]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.graceMode != null) {
      json[r'grace_mode'] = this.graceMode;
    } else {
      json[r'grace_mode'] = null;
    }
    if (this.locale != null) {
      json[r'locale'] = this.locale;
    } else {
      json[r'locale'] = null;
    }
    json[r'notifications'] = this.notifications;
    json[r'theme_mode'] = this.themeMode;
    return json;
  }

  /// Returns a new [PreferencesDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PreferencesDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PreferencesDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PreferencesDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PreferencesDto(
        graceMode: mapValueOfType<Object>(json, r'grace_mode'),
        locale: mapValueOfType<String>(json, r'locale'),
        notifications: mapValueOfType<Object>(json, r'notifications')!,
        themeMode: mapValueOfType<String>(json, r'theme_mode')!,
      );
    }
    return null;
  }

  static List<PreferencesDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PreferencesDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PreferencesDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PreferencesDto> mapFromJson(dynamic json) {
    final map = <String, PreferencesDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PreferencesDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PreferencesDto-objects as value to a dart map
  static Map<String, List<PreferencesDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PreferencesDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PreferencesDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'notifications',
    'theme_mode',
  };
}
