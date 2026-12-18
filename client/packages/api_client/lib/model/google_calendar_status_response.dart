//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GoogleCalendarStatusResponse {
  /// Returns a new [GoogleCalendarStatusResponse] instance.
  GoogleCalendarStatusResponse({
    this.calendarId,
    required this.connected,
    this.connectedAt,
    this.email,
    this.lastError,
    this.lastSyncAt,
    required this.tokenExpired,
  });

  /// Synced Google calendar id (`primary` by default).
  String? calendarId;

  /// Whether encrypted credentials are stored for this user.
  bool connected;

  /// When the account was connected (or reconnected).
  DateTime? connectedAt;

  /// Google account email, when known.
  String? email;

  /// Last recorded OAuth/provider error message (never contains tokens).
  String? lastError;

  /// When the calendar was last synced.
  DateTime? lastSyncAt;

  /// Whether the stored access token expiry has passed.
  bool tokenExpired;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GoogleCalendarStatusResponse &&
          other.calendarId == calendarId &&
          other.connected == connected &&
          other.connectedAt == connectedAt &&
          other.email == email &&
          other.lastError == lastError &&
          other.lastSyncAt == lastSyncAt &&
          other.tokenExpired == tokenExpired;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (calendarId == null ? 0 : calendarId!.hashCode) +
      (connected.hashCode) +
      (connectedAt == null ? 0 : connectedAt!.hashCode) +
      (email == null ? 0 : email!.hashCode) +
      (lastError == null ? 0 : lastError!.hashCode) +
      (lastSyncAt == null ? 0 : lastSyncAt!.hashCode) +
      (tokenExpired.hashCode);

  @override
  String toString() =>
      'GoogleCalendarStatusResponse[calendarId=$calendarId, connected=$connected, connectedAt=$connectedAt, email=$email, lastError=$lastError, lastSyncAt=$lastSyncAt, tokenExpired=$tokenExpired]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.calendarId != null) {
      json[r'calendar_id'] = this.calendarId;
    } else {
      json[r'calendar_id'] = null;
    }
    json[r'connected'] = this.connected;
    if (this.connectedAt != null) {
      json[r'connected_at'] = this.connectedAt!.toUtc().toIso8601String();
    } else {
      json[r'connected_at'] = null;
    }
    if (this.email != null) {
      json[r'email'] = this.email;
    } else {
      json[r'email'] = null;
    }
    if (this.lastError != null) {
      json[r'last_error'] = this.lastError;
    } else {
      json[r'last_error'] = null;
    }
    if (this.lastSyncAt != null) {
      json[r'last_sync_at'] = this.lastSyncAt!.toUtc().toIso8601String();
    } else {
      json[r'last_sync_at'] = null;
    }
    json[r'token_expired'] = this.tokenExpired;
    return json;
  }

  /// Returns a new [GoogleCalendarStatusResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GoogleCalendarStatusResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "GoogleCalendarStatusResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "GoogleCalendarStatusResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return GoogleCalendarStatusResponse(
        calendarId: mapValueOfType<String>(json, r'calendar_id'),
        connected: mapValueOfType<bool>(json, r'connected')!,
        connectedAt: mapDateTime(json, r'connected_at', r''),
        email: mapValueOfType<String>(json, r'email'),
        lastError: mapValueOfType<String>(json, r'last_error'),
        lastSyncAt: mapDateTime(json, r'last_sync_at', r''),
        tokenExpired: mapValueOfType<bool>(json, r'token_expired')!,
      );
    }
    return null;
  }

  static List<GoogleCalendarStatusResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GoogleCalendarStatusResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GoogleCalendarStatusResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GoogleCalendarStatusResponse> mapFromJson(dynamic json) {
    final map = <String, GoogleCalendarStatusResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GoogleCalendarStatusResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GoogleCalendarStatusResponse-objects as value to a dart map
  static Map<String, List<GoogleCalendarStatusResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GoogleCalendarStatusResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GoogleCalendarStatusResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'connected',
    'token_expired',
  };
}
