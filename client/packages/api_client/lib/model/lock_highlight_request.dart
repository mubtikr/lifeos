//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LockHighlightRequest {
  /// Returns a new [LockHighlightRequest] instance.
  LockHighlightRequest({
    this.blockerTag,
    required this.category,
    this.date,
    this.scheduledEnd,
    this.scheduledStart,
    required this.title,
  });

  /// Optional blocker tag.
  String? blockerTag;

  /// `urgency`, `satisfaction` or `joy`.
  String category;

  /// The day (`YYYY-MM-DD`); defaults to today in the user's timezone.
  DateTime? date;

  /// Optional scheduled window end (RFC 3339).
  DateTime? scheduledEnd;

  /// Optional scheduled window start (RFC 3339).
  DateTime? scheduledStart;

  /// The non-negotiable itself.
  String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LockHighlightRequest &&
          other.blockerTag == blockerTag &&
          other.category == category &&
          other.date == date &&
          other.scheduledEnd == scheduledEnd &&
          other.scheduledStart == scheduledStart &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (blockerTag == null ? 0 : blockerTag!.hashCode) +
      (category.hashCode) +
      (date == null ? 0 : date!.hashCode) +
      (scheduledEnd == null ? 0 : scheduledEnd!.hashCode) +
      (scheduledStart == null ? 0 : scheduledStart!.hashCode) +
      (title.hashCode);

  @override
  String toString() =>
      'LockHighlightRequest[blockerTag=$blockerTag, category=$category, date=$date, scheduledEnd=$scheduledEnd, scheduledStart=$scheduledStart, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.blockerTag != null) {
      json[r'blocker_tag'] = this.blockerTag;
    } else {
      json[r'blocker_tag'] = null;
    }
    json[r'category'] = this.category;
    if (this.date != null) {
      json[r'date'] = _dateFormatter.format(this.date!.toUtc());
    } else {
      json[r'date'] = null;
    }
    if (this.scheduledEnd != null) {
      json[r'scheduled_end'] = this.scheduledEnd!.toUtc().toIso8601String();
    } else {
      json[r'scheduled_end'] = null;
    }
    if (this.scheduledStart != null) {
      json[r'scheduled_start'] = this.scheduledStart!.toUtc().toIso8601String();
    } else {
      json[r'scheduled_start'] = null;
    }
    json[r'title'] = this.title;
    return json;
  }

  /// Returns a new [LockHighlightRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LockHighlightRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LockHighlightRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LockHighlightRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LockHighlightRequest(
        blockerTag: mapValueOfType<String>(json, r'blocker_tag'),
        category: mapValueOfType<String>(json, r'category')!,
        date: mapDateTime(json, r'date', r''),
        scheduledEnd: mapDateTime(json, r'scheduled_end', r''),
        scheduledStart: mapDateTime(json, r'scheduled_start', r''),
        title: mapValueOfType<String>(json, r'title')!,
      );
    }
    return null;
  }

  static List<LockHighlightRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LockHighlightRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LockHighlightRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LockHighlightRequest> mapFromJson(dynamic json) {
    final map = <String, LockHighlightRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LockHighlightRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LockHighlightRequest-objects as value to a dart map
  static Map<String, List<LockHighlightRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LockHighlightRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LockHighlightRequest.listFromJson(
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
    'title',
  };
}
