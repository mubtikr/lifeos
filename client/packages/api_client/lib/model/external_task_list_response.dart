//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ExternalTaskListResponse {
  /// Returns a new [ExternalTaskListResponse] instance.
  ExternalTaskListResponse({
    required this.meta,
    this.nextCursor,
    this.tasks = const [],
  });

  /// Workspace-wide open/done totals (ignores status/due filters).
  ExternalTaskMetaDto meta;

  /// Opaque cursor for the next page, when more rows remain.
  String? nextCursor;

  /// Synced tasks in the requested page.
  List<ExternalTaskDto> tasks;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExternalTaskListResponse &&
          other.meta == meta &&
          other.nextCursor == nextCursor &&
          _deepEquality.equals(other.tasks, tasks);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (meta.hashCode) +
      (nextCursor == null ? 0 : nextCursor!.hashCode) +
      (tasks.hashCode);

  @override
  String toString() =>
      'ExternalTaskListResponse[meta=$meta, nextCursor=$nextCursor, tasks=$tasks]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'meta'] = this.meta;
    if (this.nextCursor != null) {
      json[r'next_cursor'] = this.nextCursor;
    } else {
      json[r'next_cursor'] = null;
    }
    json[r'tasks'] = this.tasks;
    return json;
  }

  /// Returns a new [ExternalTaskListResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ExternalTaskListResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ExternalTaskListResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ExternalTaskListResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ExternalTaskListResponse(
        meta: ExternalTaskMetaDto.fromJson(json[r'meta'])!,
        nextCursor: mapValueOfType<String>(json, r'next_cursor'),
        tasks: ExternalTaskDto.listFromJson(json[r'tasks']),
      );
    }
    return null;
  }

  static List<ExternalTaskListResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ExternalTaskListResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ExternalTaskListResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ExternalTaskListResponse> mapFromJson(dynamic json) {
    final map = <String, ExternalTaskListResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ExternalTaskListResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ExternalTaskListResponse-objects as value to a dart map
  static Map<String, List<ExternalTaskListResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ExternalTaskListResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ExternalTaskListResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'meta',
    'tasks',
  };
}
