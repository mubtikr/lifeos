//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PutPreferencesRequest {
  /// Returns a new [PutPreferencesRequest] instance.
  PutPreferencesRequest({
    this.graceMode,
    this.locale,
    this.notifications,
    this.themeMode,
  });

  /// Optional grace-mode sync payload.
  Object? graceMode;

  /// Locale tag (defaults to the account locale when omitted).
  String? locale;

  /// Notification preferences object (defaults to `{}`).
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  Object? notifications;

  /// `system`, `light` or `dark`.
  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  String? themeMode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PutPreferencesRequest &&
          other.graceMode == graceMode &&
          other.locale == locale &&
          other.notifications == notifications &&
          other.themeMode == themeMode;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (graceMode == null ? 0 : graceMode!.hashCode) +
      (locale == null ? 0 : locale!.hashCode) +
      (notifications == null ? 0 : notifications!.hashCode) +
      (themeMode == null ? 0 : themeMode!.hashCode);

  @override
  String toString() =>
      'PutPreferencesRequest[graceMode=$graceMode, locale=$locale, notifications=$notifications, themeMode=$themeMode]';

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
    if (this.notifications != null) {
      json[r'notifications'] = this.notifications;
    } else {
      json[r'notifications'] = null;
    }
    if (this.themeMode != null) {
      json[r'theme_mode'] = this.themeMode;
    } else {
      json[r'theme_mode'] = null;
    }
    return json;
  }

  /// Returns a new [PutPreferencesRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PutPreferencesRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PutPreferencesRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PutPreferencesRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PutPreferencesRequest(
        graceMode: mapValueOfType<Object>(json, r'grace_mode'),
        locale: mapValueOfType<String>(json, r'locale'),
        notifications: mapValueOfType<Object>(json, r'notifications'),
        themeMode: mapValueOfType<String>(json, r'theme_mode'),
      );
    }
    return null;
  }

  static List<PutPreferencesRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PutPreferencesRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PutPreferencesRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PutPreferencesRequest> mapFromJson(dynamic json) {
    final map = <String, PutPreferencesRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PutPreferencesRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PutPreferencesRequest-objects as value to a dart map
  static Map<String, List<PutPreferencesRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PutPreferencesRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PutPreferencesRequest.listFromJson(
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
