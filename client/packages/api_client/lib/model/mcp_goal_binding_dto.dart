//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class McpGoalBindingDto {
  /// Returns a new [McpGoalBindingDto] instance.
  McpGoalBindingDto({
    this.analysisTools = const [],
    required this.goalId,
    required this.goalTitle,
    this.habitId,
    required this.id,
    this.jsonpathExpr,
    required this.metricTool,
    this.pollIntervalMin,
    required this.serverId,
  });

  /// Analytical read-only tools.
  List<String> analysisTools;

  /// Bound goal id.
  String goalId;

  /// Bound goal title.
  String goalTitle;

  /// Optional auto-verified habit id.
  String? habitId;

  /// Binding id.
  String id;

  /// JSONPath expression.
  String? jsonpathExpr;

  /// Polled metric tool.
  String metricTool;

  /// Poll cadence in minutes.
  int? pollIntervalMin;

  /// Owning server id.
  String serverId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is McpGoalBindingDto &&
          _deepEquality.equals(other.analysisTools, analysisTools) &&
          other.goalId == goalId &&
          other.goalTitle == goalTitle &&
          other.habitId == habitId &&
          other.id == id &&
          other.jsonpathExpr == jsonpathExpr &&
          other.metricTool == metricTool &&
          other.pollIntervalMin == pollIntervalMin &&
          other.serverId == serverId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (analysisTools.hashCode) +
      (goalId.hashCode) +
      (goalTitle.hashCode) +
      (habitId == null ? 0 : habitId!.hashCode) +
      (id.hashCode) +
      (jsonpathExpr == null ? 0 : jsonpathExpr!.hashCode) +
      (metricTool.hashCode) +
      (pollIntervalMin == null ? 0 : pollIntervalMin!.hashCode) +
      (serverId.hashCode);

  @override
  String toString() =>
      'McpGoalBindingDto[analysisTools=$analysisTools, goalId=$goalId, goalTitle=$goalTitle, habitId=$habitId, id=$id, jsonpathExpr=$jsonpathExpr, metricTool=$metricTool, pollIntervalMin=$pollIntervalMin, serverId=$serverId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'analysis_tools'] = this.analysisTools;
    json[r'goal_id'] = this.goalId;
    json[r'goal_title'] = this.goalTitle;
    if (this.habitId != null) {
      json[r'habit_id'] = this.habitId;
    } else {
      json[r'habit_id'] = null;
    }
    json[r'id'] = this.id;
    if (this.jsonpathExpr != null) {
      json[r'jsonpath_expr'] = this.jsonpathExpr;
    } else {
      json[r'jsonpath_expr'] = null;
    }
    json[r'metric_tool'] = this.metricTool;
    if (this.pollIntervalMin != null) {
      json[r'poll_interval_min'] = this.pollIntervalMin;
    } else {
      json[r'poll_interval_min'] = null;
    }
    json[r'server_id'] = this.serverId;
    return json;
  }

  /// Returns a new [McpGoalBindingDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static McpGoalBindingDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "McpGoalBindingDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "McpGoalBindingDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return McpGoalBindingDto(
        analysisTools: json[r'analysis_tools'] is Iterable
            ? (json[r'analysis_tools'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        goalId: mapValueOfType<String>(json, r'goal_id')!,
        goalTitle: mapValueOfType<String>(json, r'goal_title')!,
        habitId: mapValueOfType<String>(json, r'habit_id'),
        id: mapValueOfType<String>(json, r'id')!,
        jsonpathExpr: mapValueOfType<String>(json, r'jsonpath_expr'),
        metricTool: mapValueOfType<String>(json, r'metric_tool')!,
        pollIntervalMin: mapValueOfType<int>(json, r'poll_interval_min'),
        serverId: mapValueOfType<String>(json, r'server_id')!,
      );
    }
    return null;
  }

  static List<McpGoalBindingDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <McpGoalBindingDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = McpGoalBindingDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, McpGoalBindingDto> mapFromJson(dynamic json) {
    final map = <String, McpGoalBindingDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = McpGoalBindingDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of McpGoalBindingDto-objects as value to a dart map
  static Map<String, List<McpGoalBindingDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<McpGoalBindingDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = McpGoalBindingDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'analysis_tools',
    'goal_id',
    'goal_title',
    'id',
    'metric_tool',
    'server_id',
  };
}
