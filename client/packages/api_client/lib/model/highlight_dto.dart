//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HighlightDto {
  /// Returns a new [HighlightDto] instance.
  HighlightDto({
    this.blockerTag,
    required this.category,
    this.completedAt,
    required this.date,
    required this.id,
    this.scheduledEnd,
    this.scheduledStart,
    required this.status,
    required this.title,
    required this.updatedAt,
    required this.version,
  });

  /// Optional blocker tag.
  String? blockerTag;

  /// `urgency`, `satisfaction` or `joy`.
  String category;

  /// When the Evening Shutdown closed it (RFC 3339).
  String? completedAt;

  /// The calendar day (`YYYY-MM-DD`).
  DateTime date;

  /// Primary key.
  String id;

  /// Optional scheduled window end (RFC 3339).
  String? scheduledEnd;

  /// Optional scheduled window start (RFC 3339).
  String? scheduledStart;

  /// `locked` or `completed`.
  String status;

  /// The non-negotiable itself.
  String title;

  /// Last write time (RFC 3339).
  String updatedAt;

  /// Optimistic version (send it back on PATCH).
  int version;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HighlightDto &&
          other.blockerTag == blockerTag &&
          other.category == category &&
          other.completedAt == completedAt &&
          other.date == date &&
          other.id == id &&
          other.scheduledEnd == scheduledEnd &&
          other.scheduledStart == scheduledStart &&
          other.status == status &&
          other.title == title &&
          other.updatedAt == updatedAt &&
          other.version == version;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (blockerTag == null ? 0 : blockerTag!.hashCode) +
      (category.hashCode) +
      (completedAt == null ? 0 : completedAt!.hashCode) +
      (date.hashCode) +
      (id.hashCode) +
      (scheduledEnd == null ? 0 : scheduledEnd!.hashCode) +
      (scheduledStart == null ? 0 : scheduledStart!.hashCode) +
      (status.hashCode) +
      (title.hashCode) +
      (updatedAt.hashCode) +
      (version.hashCode);

  @override
  String toString() =>
      'HighlightDto[blockerTag=$blockerTag, category=$category, completedAt=$completedAt, date=$date, id=$id, scheduledEnd=$scheduledEnd, scheduledStart=$scheduledStart, status=$status, title=$title, updatedAt=$updatedAt, version=$version]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.blockerTag != null) {
      json[r'blocker_tag'] = this.blockerTag;
    } else {
      json[r'blocker_tag'] = null;
    }
    json[r'category'] = this.category;
    if (this.completedAt != null) {
      json[r'completed_at'] = this.completedAt;
    } else {
      json[r'completed_at'] = null;
    }
    json[r'date'] = _dateFormatter.format(this.date.toUtc());
    json[r'id'] = this.id;
    if (this.scheduledEnd != null) {
      json[r'scheduled_end'] = this.scheduledEnd;
    } else {
      json[r'scheduled_end'] = null;
    }
    if (this.scheduledStart != null) {
      json[r'scheduled_start'] = this.scheduledStart;
    } else {
      json[r'scheduled_start'] = null;
    }
    json[r'status'] = this.status;
    json[r'title'] = this.title;
    json[r'updated_at'] = this.updatedAt;
    json[r'version'] = this.version;
    return json;
  }

  /// Returns a new [HighlightDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HighlightDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "HighlightDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "HighlightDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return HighlightDto(
        blockerTag: mapValueOfType<String>(json, r'blocker_tag'),
        category: mapValueOfType<String>(json, r'category')!,
        completedAt: mapValueOfType<String>(json, r'completed_at'),
        date: mapDateTime(json, r'date', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        scheduledEnd: mapValueOfType<String>(json, r'scheduled_end'),
        scheduledStart: mapValueOfType<String>(json, r'scheduled_start'),
        status: mapValueOfType<String>(json, r'status')!,
        title: mapValueOfType<String>(json, r'title')!,
        updatedAt: mapValueOfType<String>(json, r'updated_at')!,
        version: mapValueOfType<int>(json, r'version')!,
      );
    }
    return null;
  }

  static List<HighlightDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HighlightDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HighlightDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HighlightDto> mapFromJson(dynamic json) {
    final map = <String, HighlightDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HighlightDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HighlightDto-objects as value to a dart map
  static Map<String, List<HighlightDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HighlightDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HighlightDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'category',
    'date',
    'id',
    'status',
    'title',
    'updated_at',
    'version',
  };
}
