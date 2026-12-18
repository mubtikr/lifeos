//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TriageItemDto {
  /// Returns a new [TriageItemDto] instance.
  TriageItemDto({
    required this.count,
    required this.deepLink,
    this.detail,
    required this.id,
    required this.kind,
    required this.title,
  });

  /// Number of items awaiting triage.
  int count;

  /// Deep link into the owning module.
  String deepLink;

  /// Optional secondary line.
  String? detail;

  /// Stable group id.
  String id;

  /// Machine kind (`finance_triage`, `calendar_proposals`, ...).
  String kind;

  /// Short label clients can replace with a localized mapping.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TriageItemDto &&
          other.count == count &&
          other.deepLink == deepLink &&
          other.detail == detail &&
          other.id == id &&
          other.kind == kind &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (count.hashCode) +
      (deepLink.hashCode) +
      (detail == null ? 0 : detail!.hashCode) +
      (id.hashCode) +
      (kind.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'TriageItemDto[count=$count, deepLink=$deepLink, detail=$detail, id=$id, kind=$kind, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'count'] = this.count;
    json[r'deep_link'] = this.deepLink;
    if (this.detail != null) {
      json[r'detail'] = this.detail;
    } else {
      json[r'detail'] = null;
    }
    json[r'id'] = this.id;
    json[r'kind'] = this.kind;
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [TriageItemDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TriageItemDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TriageItemDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TriageItemDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TriageItemDto(
        count: mapValueOfType<int>(json, r'count')!,
        deepLink: mapValueOfType<String>(json, r'deep_link')!,
        detail: mapValueOfType<String>(json, r'detail'),
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<TriageItemDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TriageItemDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TriageItemDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TriageItemDto> mapFromJson(dynamic json) {
    final map = <String, TriageItemDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TriageItemDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TriageItemDto-objects as value to a dart map
  static Map<String, List<TriageItemDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TriageItemDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TriageItemDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'count',
    'deep_link',
    'id',
    'kind',
    'title',
  };
}
