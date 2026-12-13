import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_ui/lifeos_ui.dart';

/// Proves the committed generated tokens are in parity with the canonical
/// `packages/design-tokens/tokens.json` (Doc 01 §7-26, Doc 07 §1.7). Any drift
/// between the source of truth and the committed generation fails here before
/// it can ship a wrong color/spacing anywhere in `client/`.
void main() {
  final tokensFile = _locate('packages/design-tokens/tokens.json');
  final tokens =
      jsonDecode(tokensFile.readAsStringSync()) as Map<String, dynamic>;

  Color color(String hex) {
    final value = hex.replaceFirst('#', '');
    return Color.fromARGB(
      255,
      int.parse(value.substring(0, 2), radix: 16),
      int.parse(value.substring(2, 4), radix: 16),
      int.parse(value.substring(4, 6), radix: 16),
    );
  }

  String className(String key) => key[0].toUpperCase() + key.substring(1);

  test('surface and text colors match tokens.json in both modes', () {
    final expected = <String, Color>{};
    for (final section in ['surfaces', 'text']) {
      final map = tokens[section] as Map<String, dynamic>;
      for (final entry in map.entries) {
        final modes = entry.value as Map<String, dynamic>;
        expected['$section${className(entry.key)}Dark'] = color(
          modes['dark'] as String,
        );
        expected['$section${className(entry.key)}Light'] = color(
          modes['light'] as String,
        );
      }
    }
    final actual = <String, Color>{
      'surfacesCanvasDark': LifeOSTokens.surfacesCanvasDark,
      'surfacesCanvasLight': LifeOSTokens.surfacesCanvasLight,
      'surfacesSurfaceDark': LifeOSTokens.surfacesSurfaceDark,
      'surfacesSurfaceLight': LifeOSTokens.surfacesSurfaceLight,
      'surfacesElevatedDark': LifeOSTokens.surfacesElevatedDark,
      'surfacesElevatedLight': LifeOSTokens.surfacesElevatedLight,
      'surfacesBorderSubtleDark': LifeOSTokens.surfacesBorderSubtleDark,
      'surfacesBorderSubtleLight': LifeOSTokens.surfacesBorderSubtleLight,
      'textPrimaryDark': LifeOSTokens.textPrimaryDark,
      'textPrimaryLight': LifeOSTokens.textPrimaryLight,
      'textSecondaryDark': LifeOSTokens.textSecondaryDark,
      'textSecondaryLight': LifeOSTokens.textSecondaryLight,
      'textMutedDark': LifeOSTokens.textMutedDark,
      'textMutedLight': LifeOSTokens.textMutedLight,
      'textOnAccentDark': LifeOSTokens.textOnAccentDark,
      'textOnAccentLight': LifeOSTokens.textOnAccentLight,
    };
    expect(actual.keys.toSet(), expected.keys.toSet());
    for (final entry in expected.entries) {
      expect(actual[entry.key], entry.value, reason: entry.key);
    }
  });

  test('pillar and status colors match tokens.json', () {
    final expectedPillars = <String, Color>{};
    (tokens['pillars'] as Map<String, dynamic>).forEach((name, value) {
      expectedPillars['pillar${className(name)}'] = color(value as String);
    });
    final actualPillars = <String, Color>{
      'pillarHighlight': LifeOSTokens.pillarHighlight,
      'pillarSpiritual': LifeOSTokens.pillarSpiritual,
      'pillarHealth': LifeOSTokens.pillarHealth,
      'pillarFinance': LifeOSTokens.pillarFinance,
      'pillarFamily': LifeOSTokens.pillarFamily,
      'pillarKnowledge': LifeOSTokens.pillarKnowledge,
    };
    expect(actualPillars.keys.toSet(), expectedPillars.keys.toSet());
    for (final entry in expectedPillars.entries) {
      expect(actualPillars[entry.key], entry.value, reason: entry.key);
    }

    final expectedStatus = <String, Color>{};
    (tokens['status'] as Map<String, dynamic>).forEach((name, value) {
      expectedStatus['status${className(name)}'] = color(value as String);
    });
    final actualStatus = <String, Color>{
      'statusUrgent': LifeOSTokens.statusUrgent,
      'statusWarning': LifeOSTokens.statusWarning,
      'statusPositive': LifeOSTokens.statusPositive,
    };
    expect(actualStatus.keys.toSet(), expectedStatus.keys.toSet());
    for (final entry in expectedStatus.entries) {
      expect(actualStatus[entry.key], entry.value, reason: entry.key);
    }
  });

  test('spacing, radius and motion match tokens.json', () {
    final spacing = tokens['spacing'] as Map<String, dynamic>;
    expect(LifeOSTokens.spaceUnit, spacing['unit']);
    expect(LifeOSTokens.spaceXs, spacing['xs']);
    expect(LifeOSTokens.spaceSm, spacing['sm']);
    expect(LifeOSTokens.spaceMd, spacing['md']);
    expect(LifeOSTokens.spaceLg, spacing['lg']);
    expect(LifeOSTokens.spaceXl, spacing['xl']);
    expect(LifeOSTokens.spaceTouchTarget, spacing['touchTarget']);

    final radius = tokens['radius'] as Map<String, dynamic>;
    expect(LifeOSTokens.radiusCardIos, radius['cardIos']);
    expect(LifeOSTokens.radiusCardMacos, radius['cardMacos']);
    expect(LifeOSTokens.radiusSheet, radius['sheet']);

    final motion = tokens['motion'] as Map<String, dynamic>;
    expect(
      LifeOSTokens.motionStandard,
      Duration(milliseconds: motion['standardMs'] as int),
    );
    expect(
      LifeOSTokens.motionMax,
      Duration(milliseconds: motion['maxMs'] as int),
    );
    expect(LifeOSTokens.springResponse, motion['springResponse']);
    expect(
      LifeOSTokens.springDampingFraction,
      motion['springDampingFraction'],
    );
    expect(
      LifeOSTokens.pillarTintAlpha,
      (tokens['tints'] as Map<String, dynamic>)['pillarAlpha'],
    );
  });

  test('SwiftUI generation matches tokens.json value-for-value', () {
    final swiftFile = _locate(
      'packages/design-tokens/swift/LifeOSTokens.swift',
    );
    final swift = swiftFile.readAsStringSync();

    // Expected constant name → RGB hex from the canonical JSON.
    final expected = <String, String>{};
    for (final section in ['surfaces', 'text']) {
      final map = tokens[section] as Map<String, dynamic>;
      for (final entry in map.entries) {
        final modes = entry.value as Map<String, dynamic>;
        expected['${section}${className(entry.key)}Dark'] =
            modes['dark'] as String;
        expected['${section}${className(entry.key)}Light'] =
            modes['light'] as String;
      }
    }
    (tokens['pillars'] as Map<String, dynamic>).forEach((name, value) {
      expected['pillar${className(name)}'] = value as String;
    });
    (tokens['status'] as Map<String, dynamic>).forEach((name, value) {
      expected['status${className(name)}'] = value as String;
    });

    final actual = <String, String>{};
    final colorLine = RegExp(
      r'static let (\w+) = Color\(hex: (0x[0-9A-F]{6})\)',
    );
    for (final line in swift.split('\n')) {
      final match = colorLine.firstMatch(line);
      if (match != null) {
        actual[match.group(1)!] = '#${match.group(2)!.substring(2)}';
      }
    }
    expect(actual.keys.toSet(), expected.keys.toSet());
    for (final entry in expected.entries) {
      expect(actual[entry.key], entry.value.toUpperCase(), reason: entry.key);
    }

    // Numeric tokens: spacing, radius, motion, tint — exact values, not
    // presence.
    final spacing = tokens['spacing'] as Map<String, dynamic>;
    for (final entry in spacing.entries) {
      final expectedValue = (entry.value as num).toDouble();
      expect(
        swift,
        contains(
          'static let space${className(entry.key)}: CGFloat = $expectedValue',
        ),
        reason: 'space${entry.key}',
      );
    }
    final radius = tokens['radius'] as Map<String, dynamic>;
    for (final entry in radius.entries) {
      final expectedValue = (entry.value as num).toDouble();
      expect(
        swift,
        contains(
          'static let radius${className(entry.key)}: CGFloat = $expectedValue',
        ),
        reason: 'radius${entry.key}',
      );
    }
    final motion = tokens['motion'] as Map<String, dynamic>;
    expect(
      swift,
      contains('static let motionStandardMs: Double = ${motion['standardMs']}'),
    );
    expect(
      swift,
      contains('static let motionMaxMs: Double = ${motion['maxMs']}'),
    );
    expect(
      swift,
      contains(
        'static let springResponse: Double = ${motion['springResponse']}',
      ),
    );
    expect(
      swift,
      contains(
        'static let springDampingFraction: Double = '
        '${motion['springDampingFraction']}',
      ),
    );
    expect(
      swift,
      contains(
        'static let pillarTintAlpha: Double = '
        '${(tokens['tints'] as Map<String, dynamic>)['pillarAlpha']}',
      ),
    );
  });
}

/// Finds a repo-relative path whether tests run from the package directory
/// (melos) or the repo root (`flutter test client/...`).
File _locate(String relative) {
  var dir = Directory.current;
  for (var depth = 0; depth < 6; depth++) {
    final candidate = File('${dir.path}/$relative');
    if (candidate.existsSync()) {
      return candidate;
    }
    dir = dir.parent;
  }
  fail('Could not locate $relative from ${Directory.current.path}');
}
