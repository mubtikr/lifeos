//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class KnowledgeModuleDto {
  /// Returns a new [KnowledgeModuleDto] instance.
  KnowledgeModuleDto({
    required this.readingNowCount,
    this.readingNowTitle,
  });

  /// In-progress knowledge items.
  int readingNowCount;

  /// Title of the most recently touched in-progress item.
  String? readingNowTitle;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KnowledgeModuleDto &&
          other.readingNowCount == readingNowCount &&
          other.readingNowTitle == readingNowTitle;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (readingNowCount.hashCode) +
      (readingNowTitle == null ? 0 : readingNowTitle!.hashCode);

  @override
  String toString() =>
      'KnowledgeModuleDto[readingNowCount=$readingNowCount, readingNowTitle=$readingNowTitle]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'reading_now_count'] = this.readingNowCount;
    if (this.readingNowTitle != null) {
      json[r'reading_now_title'] = this.readingNowTitle;
    } else {
      json[r'reading_now_title'] = null;
    }
    return json;
  }

  /// Returns a new [KnowledgeModuleDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static KnowledgeModuleDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "KnowledgeModuleDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "KnowledgeModuleDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return KnowledgeModuleDto(
        readingNowCount: mapValueOfType<int>(json, r'reading_now_count')!,
        readingNowTitle: mapValueOfType<String>(json, r'reading_now_title'),
      );
    }
    return null;
  }

  static List<KnowledgeModuleDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <KnowledgeModuleDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = KnowledgeModuleDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, KnowledgeModuleDto> mapFromJson(dynamic json) {
    final map = <String, KnowledgeModuleDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = KnowledgeModuleDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of KnowledgeModuleDto-objects as value to a dart map
  static Map<String, List<KnowledgeModuleDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<KnowledgeModuleDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = KnowledgeModuleDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'reading_now_count',
  };
}
