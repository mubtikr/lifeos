//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MemoryDayDto {
  /// Returns a new [MemoryDayDto] instance.
  MemoryDayDto({
    this.date,
    this.reviewId,
    this.sentence,
    this.thumbnail,
    this.thumbnailR2Key,
    this.thumbnailUrl,
  });

  /// Calendar day (`YYYY-MM-DD`).
  String? date;

  /// Memory anchor id the day links to.
  String? reviewId;

  /// Single distinguishing sentence for the day.
  String? sentence;

  /// Compact thumbnail reference alias.
  String? thumbnail;

  /// Object-storage key of the day's photo.
  String? thumbnailR2Key;

  /// Optional thumbnail URL.
  String? thumbnailUrl;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MemoryDayDto &&
          other.date == date &&
          other.reviewId == reviewId &&
          other.sentence == sentence &&
          other.thumbnail == thumbnail &&
          other.thumbnailR2Key == thumbnailR2Key &&
          other.thumbnailUrl == thumbnailUrl;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date == null ? 0 : date!.hashCode) +
      (reviewId == null ? 0 : reviewId!.hashCode) +
      (sentence == null ? 0 : sentence!.hashCode) +
      (thumbnail == null ? 0 : thumbnail!.hashCode) +
      (thumbnailR2Key == null ? 0 : thumbnailR2Key!.hashCode) +
      (thumbnailUrl == null ? 0 : thumbnailUrl!.hashCode);

  @override
  String toString() =>
      'MemoryDayDto[date=$date, reviewId=$reviewId, sentence=$sentence, thumbnail=$thumbnail, thumbnailR2Key=$thumbnailR2Key, thumbnailUrl=$thumbnailUrl]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.date != null) {
      json[r'date'] = this.date;
    } else {
      json[r'date'] = null;
    }
    if (this.reviewId != null) {
      json[r'review_id'] = this.reviewId;
    } else {
      json[r'review_id'] = null;
    }
    if (this.sentence != null) {
      json[r'sentence'] = this.sentence;
    } else {
      json[r'sentence'] = null;
    }
    if (this.thumbnail != null) {
      json[r'thumbnail'] = this.thumbnail;
    } else {
      json[r'thumbnail'] = null;
    }
    if (this.thumbnailR2Key != null) {
      json[r'thumbnail_r2_key'] = this.thumbnailR2Key;
    } else {
      json[r'thumbnail_r2_key'] = null;
    }
    if (this.thumbnailUrl != null) {
      json[r'thumbnail_url'] = this.thumbnailUrl;
    } else {
      json[r'thumbnail_url'] = null;
    }
    return json;
  }

  /// Returns a new [MemoryDayDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MemoryDayDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "MemoryDayDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "MemoryDayDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return MemoryDayDto(
        date: mapValueOfType<String>(json, r'date'),
        reviewId: mapValueOfType<String>(json, r'review_id'),
        sentence: mapValueOfType<String>(json, r'sentence'),
        thumbnail: mapValueOfType<String>(json, r'thumbnail'),
        thumbnailR2Key: mapValueOfType<String>(json, r'thumbnail_r2_key'),
        thumbnailUrl: mapValueOfType<String>(json, r'thumbnail_url'),
      );
    }
    return null;
  }

  static List<MemoryDayDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MemoryDayDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MemoryDayDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MemoryDayDto> mapFromJson(dynamic json) {
    final map = <String, MemoryDayDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MemoryDayDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MemoryDayDto-objects as value to a dart map
  static Map<String, List<MemoryDayDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MemoryDayDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MemoryDayDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{};
}
