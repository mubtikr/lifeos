//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TodayHighlightDto {
  /// Returns a new [TodayHighlightDto] instance.
  TodayHighlightDto({
    required this.category,
    required this.id,
    this.scheduledEnd,
    this.scheduledStart,
    required this.status,
    required this.title,
  });

  /// `urgency`, `satisfaction` or `joy`.
  String category;

  /// Highlight id.
  String id;

  /// ISO-8601 planned end.
  String? scheduledEnd;

  /// ISO-8601 planned start.
  String? scheduledStart;

  /// `locked` or `completed`.
  String status;

  /// Title.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TodayHighlightDto &&
          other.category == category &&
          other.id == id &&
          other.scheduledEnd == scheduledEnd &&
          other.scheduledStart == scheduledStart &&
          other.status == status &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (category.hashCode) +
      (id.hashCode) +
      (scheduledEnd == null ? 0 : scheduledEnd!.hashCode) +
      (scheduledStart == null ? 0 : scheduledStart!.hashCode) +
      (status.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'TodayHighlightDto[category=$category, id=$id, scheduledEnd=$scheduledEnd, scheduledStart=$scheduledStart, status=$status, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'category'] = this.category;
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
    return json;
  }

  /// Returns a new [TodayHighlightDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TodayHighlightDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TodayHighlightDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TodayHighlightDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TodayHighlightDto(
        category: mapValueOfType<String>(json, r'category')!,
        id: mapValueOfType<String>(json, r'id')!,
        scheduledEnd: mapValueOfType<String>(json, r'scheduled_end'),
        scheduledStart: mapValueOfType<String>(json, r'scheduled_start'),
        status: mapValueOfType<String>(json, r'status')!,
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<TodayHighlightDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TodayHighlightDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TodayHighlightDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TodayHighlightDto> mapFromJson(dynamic json) {
    final map = <String, TodayHighlightDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TodayHighlightDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TodayHighlightDto-objects as value to a dart map
  static Map<String, List<TodayHighlightDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TodayHighlightDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TodayHighlightDto.listFromJson(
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
    'id',
    'status',
    'title',
  };
}
