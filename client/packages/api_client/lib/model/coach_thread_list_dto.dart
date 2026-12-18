//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoachThreadListDto {
  /// Returns a new [CoachThreadListDto] instance.
  CoachThreadListDto({
    this.threads = const [],
  });

  /// Threads ordered by most recent update.
  List<CoachThreadDto> threads;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoachThreadListDto &&
          _deepEquality.equals(other.threads, threads);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (threads.hashCode);

  @override
  String toString() => 'CoachThreadListDto[threads=$threads]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'threads'] = this.threads;
    return json;
  }

  /// Returns a new [CoachThreadListDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoachThreadListDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CoachThreadListDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CoachThreadListDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CoachThreadListDto(
        threads: CoachThreadDto.listFromJson(json[r'threads']),
      );
    }
    return null;
  }

  static List<CoachThreadListDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CoachThreadListDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoachThreadListDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoachThreadListDto> mapFromJson(dynamic json) {
    final map = <String, CoachThreadListDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoachThreadListDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoachThreadListDto-objects as value to a dart map
  static Map<String, List<CoachThreadListDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CoachThreadListDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoachThreadListDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'threads',
  };
}
