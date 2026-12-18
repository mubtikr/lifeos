//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WarRoomInspectorDto {
  /// Returns a new [WarRoomInspectorDto] instance.
  WarRoomInspectorDto({
    this.briefing,
    this.clickupTasks = const [],
    required this.clickupTasksMeta,
    this.clickupTasksNextCursor,
    this.latestReview,
    this.linkedNotes = const [],
  });

  /// Cached Morning Briefing for the week-end day, when one was generated.
  BriefingDto? briefing;

  /// Open synced ClickUp tasks (first page, due-date ordered).
  List<ExternalTaskDto> clickupTasks;

  /// Workspace-wide open/done ClickUp task totals.
  ExternalTaskMetaDto clickupTasksMeta;

  /// Cursor for the next ClickUp task page, when more rows remain.
  String? clickupTasksNextCursor;

  /// Latest persisted Weekly Life Review, when one exists.
  WeeklyReviewDto? latestReview;

  /// Memory anchors captured in the week, oldest first.
  List<MemoryAnchorDto> linkedNotes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WarRoomInspectorDto &&
          other.briefing == briefing &&
          _deepEquality.equals(other.clickupTasks, clickupTasks) &&
          other.clickupTasksMeta == clickupTasksMeta &&
          other.clickupTasksNextCursor == clickupTasksNextCursor &&
          other.latestReview == latestReview &&
          _deepEquality.equals(other.linkedNotes, linkedNotes);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (briefing == null ? 0 : briefing!.hashCode) +
      (clickupTasks.hashCode) +
      (clickupTasksMeta.hashCode) +
      (clickupTasksNextCursor == null ? 0 : clickupTasksNextCursor!.hashCode) +
      (latestReview == null ? 0 : latestReview!.hashCode) +
      (linkedNotes.hashCode);

  @override
  String toString() =>
      'WarRoomInspectorDto[briefing=$briefing, clickupTasks=$clickupTasks, clickupTasksMeta=$clickupTasksMeta, clickupTasksNextCursor=$clickupTasksNextCursor, latestReview=$latestReview, linkedNotes=$linkedNotes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.briefing != null) {
      json[r'briefing'] = this.briefing;
    } else {
      json[r'briefing'] = null;
    }
    json[r'clickup_tasks'] = this.clickupTasks;
    json[r'clickup_tasks_meta'] = this.clickupTasksMeta;
    if (this.clickupTasksNextCursor != null) {
      json[r'clickup_tasks_next_cursor'] = this.clickupTasksNextCursor;
    } else {
      json[r'clickup_tasks_next_cursor'] = null;
    }
    if (this.latestReview != null) {
      json[r'latest_review'] = this.latestReview;
    } else {
      json[r'latest_review'] = null;
    }
    json[r'linked_notes'] = this.linkedNotes;
    return json;
  }

  /// Returns a new [WarRoomInspectorDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WarRoomInspectorDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "WarRoomInspectorDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "WarRoomInspectorDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return WarRoomInspectorDto(
        briefing: BriefingDto.fromJson(json[r'briefing']),
        clickupTasks: ExternalTaskDto.listFromJson(json[r'clickup_tasks']),
        clickupTasksMeta:
            ExternalTaskMetaDto.fromJson(json[r'clickup_tasks_meta'])!,
        clickupTasksNextCursor:
            mapValueOfType<String>(json, r'clickup_tasks_next_cursor'),
        latestReview: WeeklyReviewDto.fromJson(json[r'latest_review']),
        linkedNotes: MemoryAnchorDto.listFromJson(json[r'linked_notes']),
      );
    }
    return null;
  }

  static List<WarRoomInspectorDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <WarRoomInspectorDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WarRoomInspectorDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WarRoomInspectorDto> mapFromJson(dynamic json) {
    final map = <String, WarRoomInspectorDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WarRoomInspectorDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WarRoomInspectorDto-objects as value to a dart map
  static Map<String, List<WarRoomInspectorDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<WarRoomInspectorDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WarRoomInspectorDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'clickup_tasks',
    'clickup_tasks_meta',
    'linked_notes',
  };
}
