//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LogPrayerResponse {
  /// Returns a new [LogPrayerResponse] instance.
  LogPrayerResponse({
    required this.log,
    required this.persisted,
  });

  /// The stored (or replayed) prayer log.
  PrayerLogDto log;

  /// True only for the call that inserted the row.
  bool persisted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LogPrayerResponse &&
          other.log == log &&
          other.persisted == persisted;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (log.hashCode) + (persisted.hashCode);

  @override
  String toString() => 'LogPrayerResponse[log=$log, persisted=$persisted]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'log'] = this.log;
    json[r'persisted'] = this.persisted;
    return json;
  }

  /// Returns a new [LogPrayerResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LogPrayerResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LogPrayerResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LogPrayerResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LogPrayerResponse(
        log: PrayerLogDto.fromJson(json[r'log'])!,
        persisted: mapValueOfType<bool>(json, r'persisted')!,
      );
    }
    return null;
  }

  static List<LogPrayerResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LogPrayerResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LogPrayerResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LogPrayerResponse> mapFromJson(dynamic json) {
    final map = <String, LogPrayerResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LogPrayerResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LogPrayerResponse-objects as value to a dart map
  static Map<String, List<LogPrayerResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LogPrayerResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LogPrayerResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'log',
    'persisted',
  };
}
