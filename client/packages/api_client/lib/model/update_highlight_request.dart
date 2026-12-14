//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateHighlightRequest {
  /// Returns a new [UpdateHighlightRequest] instance.
  UpdateHighlightRequest({
    this.blockerTag,
    required this.category,
    this.date,
    this.scheduledEnd,
    this.scheduledStart,
    this.status,
    required this.title,
    required this.version,
  });

  /// Optional blocker tag (replaces the stored one).
  String? blockerTag;

  /// `urgency`, `satisfaction` or `joy`.
  String category;

  /// The day (`YYYY-MM-DD`); defaults to today in the user's timezone.
  DateTime? date;

  /// Optional scheduled window end (replaces the stored one).
  DateTime? scheduledEnd;

  /// Optional scheduled window start (replaces the stored one).
  DateTime? scheduledStart;

  /// Optional lifecycle transition (`completed`).
  String? status;

  /// The non-negotiable itself.
  String title;

  /// The optimistic version the client last read.
  int version;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateHighlightRequest &&
          other.blockerTag == blockerTag &&
          other.category == category &&
          other.date == date &&
          other.scheduledEnd == scheduledEnd &&
          other.scheduledStart == scheduledStart &&
          other.status == status &&
          other.title == title &&
          other.version == version;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (blockerTag == null ? 0 : blockerTag!.hashCode) +
      (category.hashCode) +
      (date == null ? 0 : date!.hashCode) +
      (scheduledEnd == null ? 0 : scheduledEnd!.hashCode) +
      (scheduledStart == null ? 0 : scheduledStart!.hashCode) +
      (status == null ? 0 : status!.hashCode) +
      (title.hashCode) +
      (version.hashCode);

  @override
  String toString() =>
      'UpdateHighlightRequest[blockerTag=$blockerTag, category=$category, date=$date, scheduledEnd=$scheduledEnd, scheduledStart=$scheduledStart, status=$status, title=$title, version=$version]';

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
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    json[r'title'] = this.title;
    json[r'version'] = this.version;
    return json;
  }

  /// Returns a new [UpdateHighlightRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateHighlightRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "UpdateHighlightRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "UpdateHighlightRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return UpdateHighlightRequest(
        blockerTag: mapValueOfType<String>(json, r'blocker_tag'),
        category: mapValueOfType<String>(json, r'category')!,
        date: mapDateTime(json, r'date', r''),
        scheduledEnd: mapDateTime(json, r'scheduled_end', r''),
        scheduledStart: mapDateTime(json, r'scheduled_start', r''),
        status: mapValueOfType<String>(json, r'status'),
        title: mapValueOfType<String>(json, r'title')!,
        version: mapValueOfType<int>(json, r'version')!,
      );
    }
    return null;
  }

  static List<UpdateHighlightRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateHighlightRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateHighlightRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateHighlightRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateHighlightRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateHighlightRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateHighlightRequest-objects as value to a dart map
  static Map<String, List<UpdateHighlightRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateHighlightRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateHighlightRequest.listFromJson(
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
    'version',
  };
}
