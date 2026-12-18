//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrivacyActionDto {
  /// Returns a new [PrivacyActionDto] instance.
  PrivacyActionDto({
    required this.listeningPaused,
    required this.purge,
    required this.status,
  });

  /// Whether listening is paused.
  bool listeningPaused;

  /// Purge counts.
  PurgeCountsDto purge;

  /// Action status.
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrivacyActionDto &&
          other.listeningPaused == listeningPaused &&
          other.purge == purge &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (listeningPaused.hashCode) + (purge.hashCode) + (status.hashCode);

  @override
  String toString() =>
      'PrivacyActionDto[listeningPaused=$listeningPaused, purge=$purge, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'listening_paused'] = this.listeningPaused;
    json[r'purge'] = this.purge;
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [PrivacyActionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrivacyActionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PrivacyActionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PrivacyActionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PrivacyActionDto(
        listeningPaused: mapValueOfType<bool>(json, r'listening_paused')!,
        purge: PurgeCountsDto.fromJson(json[r'purge'])!,
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<PrivacyActionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrivacyActionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrivacyActionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrivacyActionDto> mapFromJson(dynamic json) {
    final map = <String, PrivacyActionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrivacyActionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrivacyActionDto-objects as value to a dart map
  static Map<String, List<PrivacyActionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrivacyActionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrivacyActionDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'listening_paused',
    'purge',
    'status',
  };
}
