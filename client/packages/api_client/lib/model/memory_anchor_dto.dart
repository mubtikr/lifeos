//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MemoryAnchorDto {
  /// Returns a new [MemoryAnchorDto] instance.
  MemoryAnchorDto({
    required this.date,
    this.energyRating,
    this.focusRating,
    required this.id,
    this.photoR2Key,
    required this.sentence,
    required this.updatedAt,
    required this.version,
  });

  /// The calendar day (`YYYY-MM-DD`).
  DateTime date;

  /// Energy Level, 1–5.
  int? energyRating;

  /// Focus Integrity, 1–5.
  int? focusRating;

  /// Primary key.
  String id;

  /// Object-storage key of the day's photo, when uploaded.
  String? photoR2Key;

  /// The single distinguishing sentence.
  String sentence;

  /// Last write time (RFC 3339).
  String updatedAt;

  /// Optimistic version.
  int version;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MemoryAnchorDto &&
          other.date == date &&
          other.energyRating == energyRating &&
          other.focusRating == focusRating &&
          other.id == id &&
          other.photoR2Key == photoR2Key &&
          other.sentence == sentence &&
          other.updatedAt == updatedAt &&
          other.version == version;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (energyRating == null ? 0 : energyRating!.hashCode) +
      (focusRating == null ? 0 : focusRating!.hashCode) +
      (id.hashCode) +
      (photoR2Key == null ? 0 : photoR2Key!.hashCode) +
      (sentence.hashCode) +
      (updatedAt.hashCode) +
      (version.hashCode);

  @override
  String toString() =>
      'MemoryAnchorDto[date=$date, energyRating=$energyRating, focusRating=$focusRating, id=$id, photoR2Key=$photoR2Key, sentence=$sentence, updatedAt=$updatedAt, version=$version]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    if (this.energyRating != null) {
      json[r'energy_rating'] = this.energyRating;
    } else {
      json[r'energy_rating'] = null;
    }
    if (this.focusRating != null) {
      json[r'focus_rating'] = this.focusRating;
    } else {
      json[r'focus_rating'] = null;
    }
    json[r'id'] = this.id;
    if (this.photoR2Key != null) {
      json[r'photo_r2_key'] = this.photoR2Key;
    } else {
      json[r'photo_r2_key'] = null;
    }
    json[r'sentence'] = this.sentence;
    json[r'updated_at'] = this.updatedAt;
    json[r'version'] = this.version;
    return json;
  }

  /// Returns a new [MemoryAnchorDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MemoryAnchorDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MemoryAnchorDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MemoryAnchorDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MemoryAnchorDto(
        date: mapDateTime(json, r'date', r'')!,
        energyRating: mapValueOfType<int>(json, r'energy_rating'),
        focusRating: mapValueOfType<int>(json, r'focus_rating'),
        id: mapValueOfType<String>(json, r'id')!,
        photoR2Key: mapValueOfType<String>(json, r'photo_r2_key'),
        sentence: mapValueOfType<String>(json, r'sentence')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
        version: mapValueOfType<int>(json, r'version')!,
      );
    }
    return null;
  }

  static List<MemoryAnchorDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MemoryAnchorDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MemoryAnchorDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MemoryAnchorDto> mapFromJson(dynamic json) {
    final map = <String, MemoryAnchorDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MemoryAnchorDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MemoryAnchorDto-objects as value to a dart map
  static Map<String, List<MemoryAnchorDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MemoryAnchorDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MemoryAnchorDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'id',
    'sentence',
    'updated_at',
    'version',
  };
}
