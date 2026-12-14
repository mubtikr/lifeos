//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ProblemDetails {
  /// Returns a new [ProblemDetails] instance.
  ProblemDetails({
    required this.code,
    required this.detail,
    required this.instance,
    this.latest,
    required this.status,
    required this.title,
    required this.type,
  });

  String code;

  String detail;

  String instance;

  /// RFC 7807 §3.2 extension member: the latest server payload behind a `409 Conflict` (omitted on every other problem).
  Object? latest;

  /// Minimum value: 0
  int status;

  String title;

  String type;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProblemDetails &&
          other.code == code &&
          other.detail == detail &&
          other.instance == instance &&
          other.latest == latest &&
          other.status == status &&
          other.title == title &&
          other.type == type;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (detail.hashCode) +
      (instance.hashCode) +
      (latest == null ? 0 : latest!.hashCode) +
      (status.hashCode) +
      (title.hashCode) +
      (type.hashCode);

  @override
  String toString() =>
      'ProblemDetails[code=$code, detail=$detail, instance=$instance, latest=$latest, status=$status, title=$title, type=$type]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'detail'] = this.detail;
    json[r'instance'] = this.instance;
    if (this.latest != null) {
      json[r'latest'] = this.latest;
    } else {
      json[r'latest'] = null;
    }
    json[r'status'] = this.status;
    json[r'title'] = this.title;
    json[r'type'] = this.type;
    return json;
  }

  /// Returns a new [ProblemDetails] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ProblemDetails? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ProblemDetails[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ProblemDetails[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ProblemDetails(
        code: mapValueOfType<String>(json, r'code')!,
        detail: mapValueOfType<String>(json, r'detail')!,
        instance: mapValueOfType<String>(json, r'instance')!,
        latest: mapValueOfType<Object>(json, r'latest'),
        status: mapValueOfType<int>(json, r'status')!,
        title: mapValueOfType<String>(json, r'title')!,
        type: mapValueOfType<String>(json, r'type')!,
      );
    }
    return null;
  }

  static List<ProblemDetails> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ProblemDetails>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProblemDetails.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ProblemDetails> mapFromJson(dynamic json) {
    final map = <String, ProblemDetails>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ProblemDetails.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ProblemDetails-objects as value to a dart map
  static Map<String, List<ProblemDetails>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ProblemDetails>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ProblemDetails.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'detail',
    'instance',
    'status',
    'title',
    'type',
  };
}
