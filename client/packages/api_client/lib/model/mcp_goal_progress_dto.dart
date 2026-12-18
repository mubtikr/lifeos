//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class McpGoalProgressDto {
  /// Returns a new [McpGoalProgressDto] instance.
  McpGoalProgressDto({
    required this.binding,
    this.daysSinceLastPoll,
    this.delta7d,
    required this.diagnostic,
    this.metricCurrent,
    this.metricTarget,
    required this.serverName,
    required this.serverTransport,
    this.snapshots = const [],
  });

  /// Binding metadata.
  McpGoalBindingDto binding;

  /// Whole days since the last successful poll.
  int? daysSinceLastPoll;

  /// Change over the last 7 days, when available.
  String? delta7d;

  /// `no_data` | `awaiting_poll` | `target_reached` | `regressing` | `stalled` | `building` | `on_track`.
  String diagnostic;

  /// Latest metric value as a decimal string.
  String? metricCurrent;

  /// Goal target as a decimal string.
  String? metricTarget;

  /// Owning server name.
  String serverName;

  /// Owning server transport.
  String serverTransport;

  /// Most recent snapshots in ascending time order.
  List<McpMetricSnapshotDto> snapshots;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is McpGoalProgressDto &&
          other.binding == binding &&
          other.daysSinceLastPoll == daysSinceLastPoll &&
          other.delta7d == delta7d &&
          other.diagnostic == diagnostic &&
          other.metricCurrent == metricCurrent &&
          other.metricTarget == metricTarget &&
          other.serverName == serverName &&
          other.serverTransport == serverTransport &&
          _deepEquality.equals(other.snapshots, snapshots);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (binding.hashCode) +
      (daysSinceLastPoll == null ? 0 : daysSinceLastPoll!.hashCode) +
      (delta7d == null ? 0 : delta7d!.hashCode) +
      (diagnostic.hashCode) +
      (metricCurrent == null ? 0 : metricCurrent!.hashCode) +
      (metricTarget == null ? 0 : metricTarget!.hashCode) +
      (serverName.hashCode) +
      (serverTransport.hashCode) +
      (snapshots.hashCode);

  @override
  String toString() =>
      'McpGoalProgressDto[binding=$binding, daysSinceLastPoll=$daysSinceLastPoll, delta7d=$delta7d, diagnostic=$diagnostic, metricCurrent=$metricCurrent, metricTarget=$metricTarget, serverName=$serverName, serverTransport=$serverTransport, snapshots=$snapshots]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'binding'] = this.binding;
    if (this.daysSinceLastPoll != null) {
      json[r'days_since_last_poll'] = this.daysSinceLastPoll;
    } else {
      json[r'days_since_last_poll'] = null;
    }
    if (this.delta7d != null) {
      json[r'delta_7d'] = this.delta7d;
    } else {
      json[r'delta_7d'] = null;
    }
    json[r'diagnostic'] = this.diagnostic;
    if (this.metricCurrent != null) {
      json[r'metric_current'] = this.metricCurrent;
    } else {
      json[r'metric_current'] = null;
    }
    if (this.metricTarget != null) {
      json[r'metric_target'] = this.metricTarget;
    } else {
      json[r'metric_target'] = null;
    }
    json[r'server_name'] = this.serverName;
    json[r'server_transport'] = this.serverTransport;
    json[r'snapshots'] = this.snapshots;
    return json;
  }

  /// Returns a new [McpGoalProgressDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static McpGoalProgressDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "McpGoalProgressDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "McpGoalProgressDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return McpGoalProgressDto(
        binding: McpGoalBindingDto.fromJson(json[r'binding'])!,
        daysSinceLastPoll: mapValueOfType<int>(json, r'days_since_last_poll'),
        delta7d: mapValueOfType<String>(json, r'delta_7d'),
        diagnostic: mapValueOfType<String>(json, r'diagnostic')!,
        metricCurrent: mapValueOfType<String>(json, r'metric_current'),
        metricTarget: mapValueOfType<String>(json, r'metric_target'),
        serverName: mapValueOfType<String>(json, r'server_name')!,
        serverTransport: mapValueOfType<String>(json, r'server_transport')!,
        snapshots: McpMetricSnapshotDto.listFromJson(json[r'snapshots']),
      );
    }
    return null;
  }

  static List<McpGoalProgressDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <McpGoalProgressDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = McpGoalProgressDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, McpGoalProgressDto> mapFromJson(dynamic json) {
    final map = <String, McpGoalProgressDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = McpGoalProgressDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of McpGoalProgressDto-objects as value to a dart map
  static Map<String, List<McpGoalProgressDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<McpGoalProgressDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = McpGoalProgressDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'binding',
    'diagnostic',
    'server_name',
    'server_transport',
    'snapshots',
  };
}
