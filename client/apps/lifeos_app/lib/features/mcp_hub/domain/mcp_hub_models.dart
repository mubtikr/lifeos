/// Shared MCP hub view helpers for servers, goals, habits and metrics.
library;

import 'package:api_client/api.dart';

/// Derived server connectivity shown as a status pill.
enum McpServerHealth {
  /// Server responded recently.
  online,

  /// Mac-local bridge is registered but its Mac is asleep/not responding.
  macAsleep,

  /// Remote server is currently unreachable.
  offline,
}

/// Whether [server] is the local Mac stdio bridge transport.
bool isMacStdio(McpServerDto server) => server.transport == 'mac_stdio';

/// Derives the pill state from transport and last observed reachability.
McpServerHealth serverHealth(
  McpServerDto server,
  Map<String, bool> reachable,
) {
  final known = reachable[server.id];
  if (isMacStdio(server)) {
    return (known ?? false)
        ? McpServerHealth.online
        : McpServerHealth.macAsleep;
  }
  return known == false ? McpServerHealth.offline : McpServerHealth.online;
}

/// Parses a decimal metric string, returning null for blanks or invalid text.
double? parseMetricText(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final value = double.tryParse(trimmed);
  return value != null && value.isFinite ? value : null;
}

/// Formats a numeric [value] without unnecessary trailing zeros.
String formatNumber(double value) {
  if (!value.isFinite) return '—';
  if (value == value.roundToDouble() && value.abs() < 1e15) {
    return value.toStringAsFixed(0);
  }
  var text = value.toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  text = text.replaceFirst(RegExp(r'\.$'), '');
  return text;
}

/// Formats a decimal metric string for display.
String formatMetricValue(String? raw) {
  if (raw == null) return '—';
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '—';
  final parsed = double.tryParse(trimmed);
  return parsed == null ? trimmed : formatNumber(parsed);
}

/// Clamped 0..1 goal completion ratio.
double metricProgressRatio({String? current, String? target}) {
  final currentValue = parseMetricText(current);
  final targetValue = parseMetricText(target);
  if (currentValue == null || targetValue == null || targetValue <= 0) {
    return 0;
  }
  return (currentValue / targetValue).clamp(0, 1);
}

/// Whole-number completion percentage.
int metricProgressPercent({String? current, String? target}) =>
    (metricProgressRatio(current: current, target: target) * 100).round();

/// Formats a seven-day delta with an explicit plus sign for gains.
String formatSignedDelta(String? raw) {
  final value = parseMetricText(raw);
  if (value == null) return '—';
  final formatted = formatNumber(value);
  return value > 0 ? '+$formatted' : formatted;
}

/// A goal option offered by the binding wizard.
class McpGoalOption {
  /// Creates a goal option.
  const McpGoalOption({
    required this.id,
    required this.title,
    this.metricCurrent,
    this.metricTarget,
  });

  /// Goal id.
  final String id;

  /// Goal title.
  final String title;

  /// Current metric value, when stored.
  final String? metricCurrent;

  /// Target metric value, when stored.
  final String? metricTarget;
}

/// A habit option offered by the binding wizard.
class McpHabitOption {
  /// Creates a habit option.
  const McpHabitOption({required this.id, required this.title});

  /// Habit id.
  final String id;

  /// Habit title.
  final String title;
}

Object? _readField(Map<Object?, Object?> map, String snake, String camel) =>
    map[snake] ?? map[camel];

/// Tolerantly parses `GET /api/v1/identity/goals` payloads.
List<McpGoalOption> parseGoalOptions(Object? raw) {
  final items = _itemsFrom(raw, const ['goals', 'data', 'items']);
  final options = <McpGoalOption>[];
  for (final item in items) {
    if (item is! Map) continue;
    final map = item.cast<Object?, Object?>();
    final id = _readField(map, 'id', 'id');
    final title = _readField(map, 'title', 'title');
    if (id is! String || id.isEmpty || title is! String || title.isEmpty) {
      continue;
    }
    final current = _readField(map, 'metric_current', 'metricCurrent');
    final target = _readField(map, 'metric_target', 'metricTarget');
    options.add(
      McpGoalOption(
        id: id,
        title: title,
        metricCurrent: current?.toString(),
        metricTarget: target?.toString(),
      ),
    );
  }
  return options;
}

/// Tolerantly parses `GET /api/v1/habits` payloads, keeping active habits.
List<McpHabitOption> parseHabitOptions(Object? raw) {
  final items = _itemsFrom(raw, const ['habits', 'data', 'items']);
  final options = <McpHabitOption>[];
  for (final item in items) {
    if (item is! Map) continue;
    final map = item.cast<Object?, Object?>();
    final id = _readField(map, 'id', 'id');
    final title = _readField(map, 'title', 'title');
    if (id is! String || id.isEmpty || title is! String || title.isEmpty) {
      continue;
    }
    final active = _readField(map, 'active', 'active');
    final archived = _readField(map, 'archived', 'archived');
    if (active == false || archived == true) continue;
    options.add(McpHabitOption(id: id, title: title));
  }
  return options;
}

Iterable<Object?> _itemsFrom(Object? raw, List<String> wrapperKeys) {
  var value = raw;
  if (raw is Map) {
    final map = raw.cast<Object?, Object?>();
    for (final key in wrapperKeys) {
      final candidate = map[key];
      if (candidate is List) {
        value = candidate;
        break;
      }
    }
  }
  return value is List ? value : const <Object?>[];
}

/// Client-side preview of a metric tool result at one JSONPath expression.
class McpMetricPreview {
  /// Creates a preview.
  const McpMetricPreview({
    required this.validSyntax,
    this.value,
    this.numeric,
  });

  /// Whether the JSONPath expression parsed.
  final bool validSyntax;

  /// Extracted raw value, when present.
  final Object? value;

  /// Extracted numeric value, when the metric can be parsed.
  final double? numeric;

  /// Whether any value was extracted.
  bool get found => validSyntax && value != null;

  /// Whether a usable numeric metric was extracted.
  bool get numericFound => validSyntax && numeric != null;
}
