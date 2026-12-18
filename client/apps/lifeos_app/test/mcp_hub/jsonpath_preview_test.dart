import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/mcp_hub/domain/jsonpath_preview.dart';
import 'package:lifeos_app/features/mcp_hub/domain/mcp_hub_models.dart';

import 'mcp_hub_support.dart';

void main() {
  group('extractJsonPath', () {
    final root = {
      'rating': 1640,
      'profile': {
        'name': 'Maya',
        'streak': {'days': 12},
      },
      'games': [
        {'result': 'win', 'opening': 'Sicilian'},
        {'result': 'loss', 'opening': 'Caro-Kann'},
      ],
      'odd key': true,
    };

    test('reads the root for empty and dollar expressions', () {
      expect(extractJsonPath(root, '').value, same(root));
      expect(extractJsonPath(root, r'$').value, same(root));
      expect(extractJsonPath(root, r'  $  ').value, same(root));
    });

    test('walks dotted keys, numeric indexes and bracket keys', () {
      expect(extractJsonPath(root, r'$.rating').value, 1640);
      expect(extractJsonPath(root, r'$.profile.streak.days').value, 12);
      expect(extractJsonPath(root, r'$.games[1].opening').value, 'Caro-Kann');
      expect(extractJsonPath(root, r"$['odd key']").value, isTrue);
      expect(extractJsonPath(root, r'$["odd key"]').value, isTrue);
      expect(extractJsonPath(root, 'rating').value, 1640);
      expect(extractJsonPath(root, 'profile.name').value, 'Maya');
    });

    test('collects wildcard values from lists and maps', () {
      expect(
        extractJsonPath(root, r'$.games[*].result').value,
        ['win', 'loss'],
      );
      expect(
        extractJsonPath(root, r'$.games.*.opening').value,
        ['Sicilian', 'Caro-Kann'],
      );
      expect(extractJsonPath(root, r'$.*').value, isA<List<Object?>>());
    });

    test('marks missing paths as valid but unfound', () {
      final missing = extractJsonPath(root, r'$.profile.missing');
      expect(missing.validSyntax, isTrue);
      expect(missing.found, isFalse);
      expect(missing.value, isNull);

      final outOfRange = extractJsonPath(root, r'$.games[9].result');
      expect(outOfRange.validSyntax, isTrue);
      expect(outOfRange.value, isNull);
    });

    test('rejects malformed expressions', () {
      for (final expression in [
        r'$.profile.',
        r'$.games[',
        r'$.games[abc]',
        r'$.games[-1]',
        r'$..rating',
        '*.rating',
      ]) {
        final result = extractJsonPath(root, expression);
        expect(result.validSyntax, isFalse, reason: expression);
        expect(result.found, isFalse, reason: expression);
      }
    });

    test('evaluates scalars and null roots safely', () {
      expect(extractJsonPath(42, r'$.value').value, isNull);
      expect(extractJsonPath(null, r'$.value').value, isNull);
      expect(extractJsonPath(root, r'$.profile.streak').value, {'days': 12});
    });
  });

  group('normalizeMcpToolResult', () {
    test('decodes JSON strings and leaves plain text alone', () {
      expect(normalizeMcpToolResult('{"rating":1640}'), {'rating': 1640});
      expect(normalizeMcpToolResult('[1,2]'), [1, 2]);
      expect(normalizeMcpToolResult('nothing to parse'), 'nothing to parse');
    });

    test('prefers structuredContent over content text', () {
      final raw = {
        'structuredContent': {'rating': 1700},
        'content': [
          {'type': 'text', 'text': '{"rating":1600}'},
        ],
      };
      expect(normalizeMcpToolResult(raw), {'rating': 1700});
    });

    test('unwraps MCP content list text payloads', () {
      final single = {
        'content': [
          {'type': 'text', 'text': '{"rating":1640,"streak":4}'},
        ],
      };
      expect(normalizeMcpToolResult(single), {'rating': 1640, 'streak': 4});

      final multiple = {
        'content': [
          {'type': 'text', 'text': '{"rating":1640}'},
          {'type': 'text', 'text': '{"streak":4}'},
        ],
      };
      expect(normalizeMcpToolResult(multiple), [
        {'rating': 1640},
        {'streak': 4},
      ]);

      final plain = {
        'content': [
          {'type': 'text', 'text': 'Rating updated'},
        ],
      };
      expect(normalizeMcpToolResult(plain), 'Rating updated');
    });
  });

  group('preview formatting', () {
    test('formats numbers, strings, maps and nulls', () {
      expect(formatPreviewValue(null), '—');
      expect(formatPreviewValue(1640), '1640');
      expect(formatPreviewValue(12.50), '12.5');
      expect(formatPreviewValue('building'), 'building');
      expect(formatPreviewValue({'a': 1}), '{"a":1}');
      expect(formatPreviewValue([1, 'b']), '[1,"b"]');
    });

    test('reads numeric preview values', () {
      expect(numericPreviewValue(1640), 1640);
      expect(numericPreviewValue(12.5), 12.5);
      expect(numericPreviewValue(' 1640 '), 1640);
      expect(numericPreviewValue('tall'), isNull);
      expect(numericPreviewValue(true), isNull);
      expect(numericPreviewValue(double.nan), isNull);
      expect(numericPreviewValue(double.infinity), isNull);
    });
  });

  group('metric helpers', () {
    test('parses and formats decimal metric text', () {
      expect(parseMetricText(' 1640 '), 1640);
      expect(parseMetricText(''), isNull);
      expect(parseMetricText(null), isNull);
      expect(parseMetricText('abc'), isNull);
      expect(parseMetricText('Infinity'), isNull);
      expect(formatMetricValue('1640.00'), '1640');
      expect(formatMetricValue('12.50'), '12.5');
      expect(formatMetricValue('tall'), 'tall');
      expect(formatMetricValue(null), '—');
      expect(formatNumber(double.nan), '—');
    });

    test('computes clamped progress ratios and percentages', () {
      expect(
        metricProgressRatio(current: '1640', target: '1800'),
        closeTo(0.911, 0.001),
      );
      expect(metricProgressPercent(current: '1640', target: '1800'), 91);
      expect(metricProgressRatio(current: '2000', target: '1800'), 1);
      expect(metricProgressRatio(current: '10', target: '0'), 0);
      expect(metricProgressRatio(target: '10'), 0);
      expect(metricProgressPercent(current: '5', target: '10'), 50);
    });

    test('formats signed seven-day deltas', () {
      expect(formatSignedDelta('35'), '+35');
      expect(formatSignedDelta('12.5'), '+12.5');
      expect(formatSignedDelta('-4.25'), '-4.25');
      expect(formatSignedDelta('0'), '0');
      expect(formatSignedDelta(null), '—');
    });
  });

  group('option parsing', () {
    test('parses goals from wrapper keys and snake or camel fields', () {
      final goals = parseGoalOptions({
        'goals': [
          {
            'id': 'g1',
            'title': 'Reach 1800 Elo',
            'metric_current': '1640',
            'metric_target': 1800,
          },
          {
            'id': 'g2',
            'title': 'Ship v1',
            'metricCurrent': '72',
            'metricTarget': '100',
          },
          {'id': '', 'title': 'Skipped'},
          {'id': 'g3', 'title': 7},
          'not a map',
        ],
      });
      expect(goals.map((goal) => goal.id), ['g1', 'g2']);
      expect(goals.first.metricCurrent, '1640');
      expect(goals.first.metricTarget, '1800');
      expect(goals.last.metricCurrent, '72');
    });

    test('parses active habits and skips archived or inactive ones', () {
      final habits = parseHabitOptions({
        'data': [
          {'id': 'h1', 'title': 'Daily chess puzzles'},
          {'id': 'h2', 'title': 'Old habit', 'active': false},
          {'id': 'h3', 'title': 'Archived', 'archived': true},
          {'id': 'h4', 'title': 'Deep work', 'active': true},
          {'id': '', 'title': 'Broken'},
        ],
      });
      expect(habits.map((habit) => habit.id), ['h1', 'h4']);
      expect(parseHabitOptions('nope'), isEmpty);
      expect(parseGoalOptions(null), isEmpty);
    });
  });

  group('server health', () {
    test('derives remote and mac bridge pill states', () {
      final remote = sampleRemoteServer();
      final mac = sampleMacServer();
      expect(isMacStdio(remote), isFalse);
      expect(isMacStdio(mac), isTrue);

      expect(serverHealth(remote, const {}), McpServerHealth.online);
      expect(
        serverHealth(remote, {remoteServerId: true}),
        McpServerHealth.online,
      );
      expect(
        serverHealth(remote, {remoteServerId: false}),
        McpServerHealth.offline,
      );

      expect(serverHealth(mac, const {}), McpServerHealth.macAsleep);
      expect(
        serverHealth(mac, {macServerId: false}),
        McpServerHealth.macAsleep,
      );
      expect(
        serverHealth(mac, {macServerId: true}),
        McpServerHealth.online,
      );
    });
  });
}
