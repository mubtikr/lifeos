//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FocusSettingsDto {
  /// Returns a new [FocusSettingsDto] instance.
  FocusSettingsDto({
    required this.active,
    required this.graceMode,
    this.until,
  });

  /// True while Grace mode is enabled and not past `until`.
  bool active;

  /// Whether Grace mode is enabled.
  bool graceMode;

  /// Inclusive last day of Grace mode (`YYYY-MM-DD`), when enabled.
  String? until;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusSettingsDto &&
          other.active == active &&
          other.graceMode == graceMode &&
          other.until == until;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (active.hashCode) +
      (graceMode.hashCode) +
      (until == null ? 0 : until!.hashCode);

  @override
  String toString() =>
      'FocusSettingsDto[active=$active, graceMode=$graceMode, until=$until]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'active'] = this.active;
    json[r'grace_mode'] = this.graceMode;
    if (this.until != null) {
      json[r'until'] = this.until;
    } else {
      json[r'until'] = null;
    }
    return json;
  }

  /// Returns a new [FocusSettingsDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FocusSettingsDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "FocusSettingsDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "FocusSettingsDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return FocusSettingsDto(
        active: mapValueOfType<bool>(json, r'active')!,
        graceMode: mapValueOfType<bool>(json, r'grace_mode')!,
        until: mapValueOfType<String>(json, r'until'),
      );
    }
    return null;
  }

  static List<FocusSettingsDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FocusSettingsDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FocusSettingsDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FocusSettingsDto> mapFromJson(dynamic json) {
    final map = <String, FocusSettingsDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FocusSettingsDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FocusSettingsDto-objects as value to a dart map
  static Map<String, List<FocusSettingsDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FocusSettingsDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FocusSettingsDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'active',
    'grace_mode',
  };
}
