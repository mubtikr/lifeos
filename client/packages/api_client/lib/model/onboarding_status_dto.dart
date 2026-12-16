//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OnboardingStatusDto {
  /// Returns a new [OnboardingStatusDto] instance.
  OnboardingStatusDto({
    required this.completed,
    this.completedAt,
  });

  /// True once the account has completed all three onboarding stages.
  bool completed;

  /// When completion was stamped (RFC 3339), when known.
  String? completedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OnboardingStatusDto &&
          other.completed == completed &&
          other.completedAt == completedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (completed.hashCode) + (completedAt == null ? 0 : completedAt!.hashCode);

  @override
  String toString() =>
      'OnboardingStatusDto[completed=$completed, completedAt=$completedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'completed'] = this.completed;
    if (this.completedAt != null) {
      json[r'completed_at'] = this.completedAt;
    } else {
      json[r'completed_at'] = null;
    }
    return json;
  }

  /// Returns a new [OnboardingStatusDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OnboardingStatusDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "OnboardingStatusDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "OnboardingStatusDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return OnboardingStatusDto(
        completed: mapValueOfType<bool>(json, r'completed')!,
        completedAt: mapValueOfType<String>(json, r'completed_at'),
      );
    }
    return null;
  }

  static List<OnboardingStatusDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OnboardingStatusDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OnboardingStatusDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OnboardingStatusDto> mapFromJson(dynamic json) {
    final map = <String, OnboardingStatusDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OnboardingStatusDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OnboardingStatusDto-objects as value to a dart map
  static Map<String, List<OnboardingStatusDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OnboardingStatusDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OnboardingStatusDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'completed',
  };
}
