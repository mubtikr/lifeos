//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExternalTaskMetaDto {
  /// Returns a new [ExternalTaskMetaDto] instance.
  ExternalTaskMetaDto({
    required this.totalDone,
    required this.totalOpen,
  });

  /// Completed / cancelled tasks.
  ///
  /// Minimum value: 0
  int totalDone;

  /// Open / in-progress tasks.
  ///
  /// Minimum value: 0
  int totalOpen;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExternalTaskMetaDto &&
          other.totalDone == totalDone &&
          other.totalOpen == totalOpen;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (totalDone.hashCode) + (totalOpen.hashCode);

  @override
  String toString() =>
      'ExternalTaskMetaDto[totalDone=$totalDone, totalOpen=$totalOpen]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'total_done'] = this.totalDone;
    json[r'total_open'] = this.totalOpen;
    return json;
  }

  /// Returns a new [ExternalTaskMetaDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExternalTaskMetaDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ExternalTaskMetaDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ExternalTaskMetaDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ExternalTaskMetaDto(
        totalDone: mapValueOfType<int>(json, r'total_done')!,
        totalOpen: mapValueOfType<int>(json, r'total_open')!,
      );
    }
    return null;
  }

  static List<ExternalTaskMetaDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ExternalTaskMetaDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExternalTaskMetaDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExternalTaskMetaDto> mapFromJson(dynamic json) {
    final map = <String, ExternalTaskMetaDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExternalTaskMetaDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExternalTaskMetaDto-objects as value to a dart map
  static Map<String, List<ExternalTaskMetaDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ExternalTaskMetaDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExternalTaskMetaDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'total_done',
    'total_open',
  };
}
