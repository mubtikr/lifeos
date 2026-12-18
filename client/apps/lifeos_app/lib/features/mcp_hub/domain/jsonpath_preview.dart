/// Client-side JSONPath preview used by the Goal Binding Wizard.
///
/// Supports `$`, dotted keys, quoted bracket keys, numeric indexes and `*`
/// wildcards — enough to preview metric outputs from read-only MCP tools.
library;

import 'dart:convert';

/// Result of parsing and evaluating a JSONPath expression.
class JsonPathExtraction {
  /// Creates an extraction result.
  const JsonPathExtraction({required this.validSyntax, this.value});

  /// Whether the expression parsed.
  final bool validSyntax;

  /// Extracted value, when found.
  final Object? value;

  /// Whether a non-null value was found.
  bool get found => validSyntax && value != null;
}

/// Extracts [expression] from [root].
JsonPathExtraction extractJsonPath(Object? root, String expression) {
  final segments = _parseJsonPath(expression);
  if (segments == null) {
    return const JsonPathExtraction(validSyntax: false);
  }
  return JsonPathExtraction(
    validSyntax: true,
    value: _evaluate(root, segments, 0),
  );
}

/// Unwraps MCP `content` text JSON or `structuredContent` tool results.
Object? normalizeMcpToolResult(Object? raw) {
  if (raw is String) {
    final trimmed = raw.trim();
    if ((trimmed.startsWith('{') && trimmed.endsWith('}')) ||
        (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
      try {
        return jsonDecode(trimmed);
      } on FormatException {
        return raw;
      }
    }
    return raw;
  }
  if (raw is! Map) return raw;
  final map = raw.cast<Object?, Object?>();
  final structured = map['structuredContent'] ?? map['structured_content'];
  if (structured != null) return normalizeMcpToolResult(structured);
  final content = map['content'];
  if (content is! List) return raw;
  final decoded = <Object?>[];
  String? fallbackText;
  for (final item in content) {
    if (item is Map) {
      final text = item['text'];
      if (text is String) {
        fallbackText ??= text;
        final parsed = normalizeMcpToolResult(text);
        if (parsed is! String) decoded.add(parsed);
      }
    } else if (item is String) {
      fallbackText ??= item;
      final parsed = normalizeMcpToolResult(item);
      if (parsed is! String) decoded.add(parsed);
    }
  }
  if (decoded.length == 1) return decoded.first;
  if (decoded.isNotEmpty) return decoded;
  return fallbackText ?? raw;
}

/// Formats an extracted preview value for the wizard.
String formatPreviewValue(Object? value) {
  if (value == null) return '—';
  if (value is num) return _formatNumber(value.toDouble());
  if (value is String) return value;
  if (value is Map || value is List) return jsonEncode(value);
  return value.toString();
}

/// Numeric view of an extracted value, when it can be a metric.
double? numericPreviewValue(Object? value) {
  if (value is num) {
    final parsed = value.toDouble();
    return parsed.isFinite ? parsed : null;
  }
  if (value is String) {
    final parsed = double.tryParse(value.trim());
    return parsed != null && parsed.isFinite ? parsed : null;
  }
  return null;
}

String _formatNumber(double value) {
  if (value == value.roundToDouble() && value.abs() < 1e15) {
    return value.toStringAsFixed(0);
  }
  var text = value.toStringAsFixed(2);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  text = text.replaceFirst(RegExp(r'\.$'), '');
  return text;
}

sealed class _Segment {
  const _Segment();
}

class _KeySegment extends _Segment {
  const _KeySegment(this.key);

  final String key;
}

class _IndexSegment extends _Segment {
  const _IndexSegment(this.index);

  final int index;
}

class _WildcardSegment extends _Segment {
  const _WildcardSegment();
}

List<_Segment>? _parseJsonPath(String expression) {
  final input = expression.trim();
  if (input.isEmpty) return const <_Segment>[];
  var cursor = 0;
  if (input.startsWith(r'$')) {
    cursor = 1;
  }
  final segments = <_Segment>[];
  if (cursor == 0 && input.isNotEmpty && input[0] != '[' && input[0] != '.') {
    final start = cursor;
    while (cursor < input.length &&
        input[cursor] != '.' &&
        input[cursor] != '[') {
      cursor += 1;
    }
    final key = input.substring(start, cursor);
    if (key.isEmpty || key == '*') return null;
    segments.add(_KeySegment(key));
  }
  while (cursor < input.length) {
    final char = input[cursor];
    if (char == '.') {
      cursor += 1;
      if (cursor >= input.length) return null;
      if (input[cursor] == '*') {
        segments.add(const _WildcardSegment());
        cursor += 1;
        continue;
      }
      final start = cursor;
      while (cursor < input.length &&
          input[cursor] != '.' &&
          input[cursor] != '[' &&
          input[cursor] != ']' &&
          !_isWhitespace(input[cursor])) {
        cursor += 1;
      }
      final key = input.substring(start, cursor);
      if (key.isEmpty) return null;
      segments.add(_KeySegment(key));
      continue;
    }
    if (char == '[') {
      final close = input.indexOf(']', cursor + 1);
      if (close < 0) return null;
      final inner = input.substring(cursor + 1, close).trim();
      if (inner == '*') {
        segments.add(const _WildcardSegment());
      } else if (_isQuoted(inner)) {
        final key = _unescape(inner.substring(1, inner.length - 1));
        segments.add(_KeySegment(key));
      } else {
        final index = int.tryParse(inner);
        if (index == null || index < 0) return null;
        segments.add(_IndexSegment(index));
      }
      cursor = close + 1;
      continue;
    }
    return null;
  }
  return segments;
}

bool _isQuoted(String value) {
  if (value.length < 2) return false;
  final first = value[0];
  final last = value[value.length - 1];
  return (first == "'" && last == "'") || (first == '"' && last == '"');
}

String _unescape(String value) =>
    value.replaceAll(r"\'", "'").replaceAll(r'\"', '"').replaceAll(r'\\', r'\');

bool _isWhitespace(String char) => char.trim().isEmpty;

Object? _evaluate(Object? current, List<_Segment> segments, int index) {
  if (index >= segments.length) return current;
  final segment = segments[index];
  switch (segment) {
    case _KeySegment(:final key):
      if (current is Map) {
        final map = current.cast<Object?, Object?>();
        if (!map.containsKey(key)) return null;
        return _evaluate(map[key], segments, index + 1);
      }
      return null;
    case _IndexSegment(index: final targetIndex):
      if (current is List && targetIndex >= 0 && targetIndex < current.length) {
        return _evaluate(current[targetIndex], segments, index + 1);
      }
      return null;
    case _WildcardSegment():
      if (current is List) {
        final collected = <Object?>[];
        for (final item in current) {
          final value = _evaluate(item, segments, index + 1);
          if (value != null) collected.add(value);
        }
        return collected.isEmpty ? null : collected;
      }
      if (current is Map) {
        final collected = <Object?>[];
        for (final item in current.cast<Object?, Object?>().values) {
          final value = _evaluate(item, segments, index + 1);
          if (value != null) collected.add(value);
        }
        return collected.isEmpty ? null : collected;
      }
      return null;
  }
}
