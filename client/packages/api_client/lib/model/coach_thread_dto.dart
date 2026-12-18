//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoachThreadDto {
  /// Returns a new [CoachThreadDto] instance.
  CoachThreadDto({
    this.contextPillar,
    required this.createdAt,
    required this.id,
    this.lastMessageAt,
    this.title,
    required this.updatedAt,
  });

  /// Optional pillar context bound to the thread.
  String? contextPillar;

  /// Creation instant.
  DateTime createdAt;

  /// Thread id.
  String id;

  /// Instant of the latest message, when any.
  DateTime? lastMessageAt;

  /// Optional title.
  String? title;

  /// Last update instant.
  DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoachThreadDto &&
          other.contextPillar == contextPillar &&
          other.createdAt == createdAt &&
          other.id == id &&
          other.lastMessageAt == lastMessageAt &&
          other.title == title &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (contextPillar == null ? 0 : contextPillar!.hashCode) +
      (createdAt.hashCode) +
      (id.hashCode) +
      (lastMessageAt == null ? 0 : lastMessageAt!.hashCode) +
      (title == null ? 0 : title!.hashCode) +
      (updatedAt.hashCode);

  @override
  String toString() =>
      'CoachThreadDto[contextPillar=$contextPillar, createdAt=$createdAt, id=$id, lastMessageAt=$lastMessageAt, title=$title, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.contextPillar != null) {
      json[r'context_pillar'] = this.contextPillar;
    } else {
      json[r'context_pillar'] = null;
    }
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'id'] = this.id;
    if (this.lastMessageAt != null) {
      json[r'last_message_at'] = this.lastMessageAt!.toUtc().toIso8601String();
    } else {
      json[r'last_message_at'] = null;
    }
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    json[r'updated_at'] = this.updatedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [CoachThreadDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoachThreadDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CoachThreadDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CoachThreadDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CoachThreadDto(
        contextPillar: mapValueOfType<String>(json, r'context_pillar'),
        createdAt: mapDateTime(json, r'created_at', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        lastMessageAt: mapDateTime(json, r'last_message_at', r''),
        title: mapValueOfType<String>(json, r'title'),
        updatedAt: mapDateTime(json, r'updated_at', r'')!,
      );
    }
    return null;
  }

  static List<CoachThreadDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CoachThreadDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoachThreadDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoachThreadDto> mapFromJson(dynamic json) {
    final map = <String, CoachThreadDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoachThreadDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoachThreadDto-objects as value to a dart map
  static Map<String, List<CoachThreadDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CoachThreadDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoachThreadDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'created_at',
    'id',
    'updated_at',
  };
}
