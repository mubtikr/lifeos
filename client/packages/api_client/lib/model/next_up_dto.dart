//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class NextUpDto {
  /// Returns a new [NextUpDto] instance.
  NextUpDto({
    this.endsAt,
    required this.id,
    required this.source_,
    required this.startsAt,
    required this.title,
  });

  /// ISO-8601 end timestamp, when known.
  String? endsAt;

  /// Source row id.
  String id;

  /// `clickup` or `calendar`.
  String source_;

  /// ISO-8601 start/due timestamp.
  String startsAt;

  /// Title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NextUpDto &&
          other.endsAt == endsAt &&
          other.id == id &&
          other.source_ == source_ &&
          other.startsAt == startsAt &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (endsAt == null ? 0 : endsAt!.hashCode) +
      (id.hashCode) +
      (source_.hashCode) +
      (startsAt.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'NextUpDto[endsAt=$endsAt, id=$id, source_=$source_, startsAt=$startsAt, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.endsAt != null) {
      json[r'ends_at'] = this.endsAt;
    } else {
      json[r'ends_at'] = null;
    }
    json[r'id'] = this.id;
    json[r'source'] = this.source_;
    json[r'starts_at'] = this.startsAt;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [NextUpDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static NextUpDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "NextUpDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "NextUpDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return NextUpDto(
        endsAt: mapValueOfType<String>(json, r'ends_at'),
        id: mapValueOfType<String>(json, r'id')!,
        source_: mapValueOfType<String>(json, r'source')!,
        startsAt: mapValueOfType<String>(json, r'starts_at')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<NextUpDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <NextUpDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = NextUpDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, NextUpDto> mapFromJson(dynamic json) {
    final map = <String, NextUpDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = NextUpDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of NextUpDto-objects as value to a dart map
  static Map<String, List<NextUpDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<NextUpDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = NextUpDto.listFromJson(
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
    'source',
    'starts_at',
    'title',
  };
}
