import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Brightness;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_ui/lifeos_ui.dart';

/// Proves the committed generated tokens are in parity with the canonical
/// `packages/design-tokens/tokens.json` (Doc 01 §7-26, Doc 07 §1.7), for the
/// Flutter constants and the SwiftUI extension, value-for-value.
void main() {
  final tokensFile = _locate('packages/design-tokens/tokens.json');
  final tokens =
      jsonDecode(tokensFile.readAsStringSync()) as Map<String, dynamic>;

  Color color(String hex) => Color.fromARGB(
    255,
    int.parse(hex.substring(1, 3), radix: 16),
    int.parse(hex.substring(3, 5), radix: 16),
    int.parse(hex.substring(5, 7), radix: 16),
  );

  String cap(String key) => key[0].toUpperCase() + key.substring(1);

  /// Canonical constant name → RGB hex, for every color section.
  Map<String, String> expectedColors() {
    final expected = <String, String>{};
    for (final section in ['surfaces', 'text']) {
      for (final e in (tokens[section] as Map<String, dynamic>).entries) {
        final modes = e.value as Map<String, dynamic>;
        expected['$section${cap(e.key)}Dark'] = modes['dark'] as String;
        expected['$section${cap(e.key)}Light'] = modes['light'] as String;
      }
    }
    const singular = {'pillars': 'pillar', 'status': 'status'};
    for (final section in ['pillars', 'status']) {
      for (final e in (tokens[section] as Map<String, dynamic>).entries) {
        expected['${singular[section]}${cap(e.key)}'] = e.value as String;
      }
    }
    return expected;
  }

  const actualColors = <String, Color>{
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
    'pillarHighlight': LifeOSTokens.pillarHighlight,
    'pillarSpiritual': LifeOSTokens.pillarSpiritual,
    'pillarHealth': LifeOSTokens.pillarHealth,
    'pillarFinance': LifeOSTokens.pillarFinance,
    'pillarFamily': LifeOSTokens.pillarFamily,
    'pillarKnowledge': LifeOSTokens.pillarKnowledge,
    'statusUrgent': LifeOSTokens.statusUrgent,
    'statusWarning': LifeOSTokens.statusWarning,
    'statusPositive': LifeOSTokens.statusPositive,
  };

  test('Flutter colors match tokens.json value-for-value', () {
    final expected = expectedColors();
    expect(actualColors.keys.toSet(), expected.keys.toSet());
    for (final e in expected.entries) {
      expect(actualColors[e.key], color(e.value), reason: e.key);
    }
  });

  test('spacing, radius, motion and tint match tokens.json', () {
    final spacing = tokens['spacing'] as Map<String, dynamic>;
    expect(
      [
        LifeOSTokens.spaceUnit,
        LifeOSTokens.spaceXs,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceMd,
        LifeOSTokens.spaceLg,
        LifeOSTokens.spaceXl,
        LifeOSTokens.spaceTouchTarget,
      ],
      [
        spacing['unit'],
        spacing['xs'],
        spacing['sm'],
        spacing['md'],
        spacing['lg'],
        spacing['xl'],
        spacing['touchTarget'],
      ],
    );
    final radius = tokens['radius'] as Map<String, dynamic>;
    expect(
      [
        LifeOSTokens.radiusCardIos,
        LifeOSTokens.radiusCardMacos,
        LifeOSTokens.radiusSheet,
      ],
      [radius['cardIos'], radius['cardMacos'], radius['sheet']],
    );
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
    expect(LifeOSTokens.springDampingFraction, motion['springDampingFraction']);
    expect(
      LifeOSTokens.pillarTintAlpha,
      (tokens['tints'] as Map<String, dynamic>)['pillarAlpha'],
    );
    final drift = tokens['driftBanner'] as Map<String, dynamic>;
    expect(LifeOSTokens.driftBannerWidth, drift['width']);
    expect(LifeOSTokens.driftBannerHeight, drift['height']);
    expect(LifeOSTokens.driftBannerBorderAlpha, drift['borderAlpha']);
  });

  test(
    'typography tokens match tokens.json and drive the theme (Doc 01 §4)',
    () {
      final typography = tokens['typography'] as Map<String, dynamic>;
      expect(
        LifeOSTokens.typographyFontFamilyPrimary,
        typography['fontFamilyPrimary'],
      );
      expect(
        LifeOSTokens.typographyFontFamilyArabic,
        typography['fontFamilyArabic'],
      );
      // The family is applied through ThemeData, never per-widget.
      final theme = LifeOsTheme.build(Brightness.dark);
      expect(
        theme.textTheme.bodyMedium?.fontFamily,
        LifeOSTokens.typographyFontFamilyPrimary,
      );
      expect(
        theme.textTheme.bodyMedium?.fontFamilyFallback,
        contains(LifeOSTokens.typographyFontFamilyArabic),
      );
    },
  );

  test('SwiftUI extension matches tokens.json value-for-value', () {
    final swift = _locate(
      'packages/design-tokens/swift/LifeOSTokens.swift',
    ).readAsStringSync();
    final colorLine = RegExp(
      r'static let (\w+) = Color\(hex: (0x[0-9A-F]{6})\)',
    );
    final actual = <String, String>{};
    for (final line in swift.split('\n')) {
      final m = colorLine.firstMatch(line);
      if (m != null) actual[m.group(1)!] = '#${m.group(2)!.substring(2)}';
    }
    final expected = expectedColors();
    expect(actual.keys.toSet(), expected.keys.toSet());
    for (final e in expected.entries) {
      expect(actual[e.key], e.value.toUpperCase(), reason: e.key);
    }
    // Numeric tokens: exact values, not presence.
    final spacing = tokens['spacing'] as Map<String, dynamic>;
    for (final e in spacing.entries) {
      expect(
        swift,
        contains(
          'static let space${cap(e.key)}: CGFloat = '
          '${(e.value as num).toDouble()}',
        ),
      );
    }
    final radius = tokens['radius'] as Map<String, dynamic>;
    for (final e in radius.entries) {
      expect(
        swift,
        contains(
          'static let radius${cap(e.key)}: CGFloat = '
          '${(e.value as num).toDouble()}',
        ),
      );
    }
    final motion = tokens['motion'] as Map<String, dynamic>;
    for (final e in motion.entries) {
      final name = e.key == 'standardMs'
          ? 'motionStandardMs'
          : e.key == 'maxMs'
          ? 'motionMaxMs'
          : e.key;
      final value = e.key.endsWith('Ms')
          ? '${e.value}'
          : '${(e.value as num).toDouble()}';
      expect(
        swift,
        contains('static let $name: Double = $value'),
      );
    }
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
    if (candidate.existsSync()) return candidate;
    dir = dir.parent;
  }
  fail('Could not locate $relative from ${Directory.current.path}');
}
