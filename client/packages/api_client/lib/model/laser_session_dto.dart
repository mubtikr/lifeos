//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LaserSessionDto {
  /// Returns a new [LaserSessionDto] instance.
  LaserSessionDto({
    this.endedAt,
    this.highlightId,
    required this.id,
    required this.mode,
    required this.startedAt,
  });

  /// Session end (RFC 3339); `null` while active.
  String? endedAt;

  /// The Highlight the session serves, when linked.
  String? highlightId;

  /// Primary key.
  String id;

  /// `standard`, `deep_lock` or `research`.
  String mode;

  /// Session start (RFC 3339).
  String startedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LaserSessionDto &&
          other.endedAt == endedAt &&
          other.highlightId == highlightId &&
          other.id == id &&
          other.mode == mode &&
          other.startedAt == startedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (endedAt == null ? 0 : endedAt!.hashCode) +
      (highlightId == null ? 0 : highlightId!.hashCode) +
      (id.hashCode) +
      (mode.hashCode) +
      (startedAt.hashCode);

  @override
  String toString() =>
      'LaserSessionDto[endedAt=$endedAt, highlightId=$highlightId, id=$id, mode=$mode, startedAt=$startedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.endedAt != null) {
      json[r'ended_at'] = this.endedAt;
    } else {
      json[r'ended_at'] = null;
    }
    if (this.highlightId != null) {
      json[r'highlight_id'] = this.highlightId;
    } else {
      json[r'highlight_id'] = null;
    }
    json[r'id'] = this.id;
    json[r'mode'] = this.mode;
    json[r'started_at'] = this.startedAt;
    return json;
  }

  /// Returns a new [LaserSessionDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LaserSessionDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LaserSessionDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LaserSessionDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LaserSessionDto(
        endedAt: mapValueOfType<String>(json, r'ended_at'),
        highlightId: mapValueOfType<String>(json, r'highlight_id'),
        id: mapValueOfType<String>(json, r'id')!,
        mode: mapValueOfType<String>(json, r'mode')!,
        startedAt: mapValueOfType<String>(json, r'started_at')!,
      );
    }
    return null;
  }

  static List<LaserSessionDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LaserSessionDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LaserSessionDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LaserSessionDto> mapFromJson(dynamic json) {
    final map = <String, LaserSessionDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LaserSessionDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LaserSessionDto-objects as value to a dart map
  static Map<String, List<LaserSessionDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LaserSessionDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LaserSessionDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'mode',
    'started_at',
  };
}
