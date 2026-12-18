//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TimelineProviderStatusDto {
  /// Returns a new [TimelineProviderStatusDto] instance.
  TimelineProviderStatusDto({
    required this.apple,
    required this.google,
  });

  /// Apple Calendar availability (native client bridge).
  AppleCalendarStatusDto apple;

  /// Google Calendar connection state.
  GoogleCalendarStatusResponse google;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimelineProviderStatusDto &&
          other.apple == apple &&
          other.google == google;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (apple.hashCode) + (google.hashCode);

  @override
  String toString() =>
      'TimelineProviderStatusDto[apple=$apple, google=$google]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'apple'] = this.apple;
    json[r'google'] = this.google;
    return json;
  }

  /// Returns a new [TimelineProviderStatusDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TimelineProviderStatusDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TimelineProviderStatusDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TimelineProviderStatusDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TimelineProviderStatusDto(
        apple: AppleCalendarStatusDto.fromJson(json[r'apple'])!,
        google: GoogleCalendarStatusResponse.fromJson(json[r'google'])!,
      );
    }
    return null;
  }

  static List<TimelineProviderStatusDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TimelineProviderStatusDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TimelineProviderStatusDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TimelineProviderStatusDto> mapFromJson(dynamic json) {
    final map = <String, TimelineProviderStatusDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TimelineProviderStatusDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TimelineProviderStatusDto-objects as value to a dart map
  static Map<String, List<TimelineProviderStatusDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TimelineProviderStatusDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TimelineProviderStatusDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'apple',
    'google',
  };
}
