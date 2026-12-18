import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Brightness;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_ui/lifeos_ui.dart';

/// Proves the committed generated tokens are in parity with the canonical
/// `packages/design-tokens/tokens.json` (Doc 01 §7-26, Doc 07 §1.7), for the
/// Flutter constants and the SwiftUI extension, value-for-value.
void main() {
  final tokensFile = _locate('packages/design-tokens/tokens.json');
  final tokens =
      jsonDecode(tokensFile.readAsStringSync()) as Map<String, dynamic>;
  final dartSource = _locate(
    'client/packages/lifeos_ui/lib/src/generated/lifeos_tokens.dart',
  ).readAsStringSync();
  final swiftSource = _locate(
    'packages/design-tokens/swift/LifeOSTokens.swift',
  ).readAsStringSync();

  String cap(String key) => key[0].toUpperCase() + key.substring(1);
  String dbl(num value) => value.toDouble().toString();

  const dualSections = [
    'surfaces',
    'text',
    'focus',
    'destructive',
    'statusText',
    'pillarInk',
  ];
  const singleSections = {'pillars': 'pillar', 'status': 'status'};

  Map<String, String> expectedColors() {
    final expected = <String, String>{};
    for (final section in dualSections) {
      for (final e in (tokens[section] as Map<String, dynamic>).entries) {
        final modes = e.value as Map<String, dynamic>;
        expected['$section${cap(e.key)}Dark'] = modes['dark'] as String;
        expected['$section${cap(e.key)}Light'] = modes['light'] as String;
      }
    }
    for (final section in singleSections.keys) {
      for (final e in (tokens[section] as Map<String, dynamic>).entries) {
        expected['${singleSections[section]}${cap(e.key)}'] = e.value as String;
      }
    }
    final elevation = tokens['elevation'] as Map<String, dynamic>;
    expected['elevationShadow'] = elevation['shadow'] as String;
    return expected;
  }

  /// Expected Dart constant names → right-hand side source text.
  Map<String, String> expectedDart() {
    final expected = <String, String>{};
    for (final e in expectedColors().entries) {
      final hex = e.value.replaceFirst('#', '').toUpperCase();
      expected[e.key] = 'Color(0xFF$hex)';
    }
    for (final entry in {'spacing': 'space', 'radius': 'radius'}.entries) {
      for (final e in (tokens[entry.key] as Map<String, dynamic>).entries) {
        expected['${entry.value}${cap(e.key)}'] = dbl(e.value as num);
      }
    }
    for (final e in (tokens['typography'] as Map<String, dynamic>).entries) {
      expected['typography${cap(e.key)}'] = e.value is num
          ? dbl(e.value as num)
          : "'${e.value}'";
    }
    final drift = tokens['driftBanner'] as Map<String, dynamic>;
    expected['driftBannerWidth'] = dbl(drift['width'] as num);
    expected['driftBannerHeight'] = dbl(drift['height'] as num);
    expected['driftBannerBorderAlpha'] = dbl(drift['borderAlpha'] as num);
    final motion = tokens['motion'] as Map<String, dynamic>;
    const motionNames = {
      'fastMs': 'motionFast',
      'standardMs': 'motionStandard',
      'slowMs': 'motionSlow',
      'maxMs': 'motionMax',
      'shimmerMs': 'motionShimmer',
    };
    for (final e in motionNames.entries) {
      expected[e.value] = 'Duration(milliseconds: ${motion[e.key] as int})';
    }
    expected['springResponse'] = dbl(motion['springResponse'] as num);
    expected['springDampingFraction'] = dbl(
      motion['springDampingFraction'] as num,
    );
    for (final e in (tokens['motionCurves'] as Map<String, dynamic>).entries) {
      final p = (e.value as List<dynamic>).map((v) => dbl(v as num)).join(', ');
      expected['motionCurve${cap(e.key)}'] = 'Cubic($p)';
    }
    for (final e in (tokens['opacity'] as Map<String, dynamic>).entries) {
      expected['opacity${cap(e.key)}'] = dbl(e.value as num);
    }
    final elevation = tokens['elevation'] as Map<String, dynamic>;
    for (final e in elevation.entries) {
      if (e.value is num) {
        expected['elevation${cap(e.key)}'] = dbl(e.value as num);
      }
    }
    for (final entry in {
      'breakpoints': 'breakpoint',
      'geometry': 'geometry',
      'horizon': 'horizon',
    }.entries) {
      for (final e in (tokens[entry.key] as Map<String, dynamic>).entries) {
        expected['${entry.value}${cap(e.key)}'] = dbl(e.value as num);
      }
    }
    for (final e
        in (tokens['typographyRoles'] as Map<String, dynamic>).entries) {
      final role = e.value as Map<String, dynamic>;
      final name = 'type${cap(e.key)}';
      expected['${name}Size'] = dbl(role['size'] as num);
      expected['${name}LineHeight'] = dbl(role['lineHeight'] as num);
      expected['${name}Weight'] = '${role['weight'] as int}';
      expected['${name}Tracking'] = dbl(role['tracking'] as num);
    }
    expected['pillarTintAlpha'] = dbl(
      (tokens['tints'] as Map<String, dynamic>)['pillarAlpha'] as num,
    );
    return expected;
  }

  /// Expected Swift constant names → right-hand side source text.
  Map<String, String> expectedSwift() {
    final expected = <String, String>{};
    for (final e in expectedColors().entries) {
      final hex = e.value.replaceFirst('#', '').toUpperCase();
      expected[e.key] = 'Color(hex: 0x$hex)';
    }
    for (final entry in {'spacing': 'space', 'radius': 'radius'}.entries) {
      for (final e in (tokens[entry.key] as Map<String, dynamic>).entries) {
        expected['${entry.value}${cap(e.key)}'] = dbl(e.value as num);
      }
    }
    for (final e in (tokens['typography'] as Map<String, dynamic>).entries) {
      if (e.value is num) {
        expected['typography${cap(e.key)}'] = dbl(e.value as num);
      }
    }
    final drift = tokens['driftBanner'] as Map<String, dynamic>;
    expected['driftBannerWidth'] = dbl(drift['width'] as num);
    expected['driftBannerHeight'] = dbl(drift['height'] as num);
    expected['driftBannerBorderAlpha'] = dbl(drift['borderAlpha'] as num);
    final motion = tokens['motion'] as Map<String, dynamic>;
    for (final key in [
      'fastMs',
      'standardMs',
      'slowMs',
      'maxMs',
      'shimmerMs',
    ]) {
      expected['motion${cap(key)}'] = dbl(motion[key] as num);
    }
    expected['springResponse'] = dbl(motion['springResponse'] as num);
    expected['springDampingFraction'] = dbl(
      motion['springDampingFraction'] as num,
    );
    for (final e in (tokens['motionCurves'] as Map<String, dynamic>).entries) {
      final p = (e.value as List<dynamic>).map((v) => dbl(v as num)).toList();
      final name = 'curve${cap(e.key)}';
      expected['${name}X1'] = p[0];
      expected['${name}Y1'] = p[1];
      expected['${name}X2'] = p[2];
      expected['${name}Y2'] = p[3];
    }
    for (final e in (tokens['opacity'] as Map<String, dynamic>).entries) {
      expected['opacity${cap(e.key)}'] = dbl(e.value as num);
    }
    final elevation = tokens['elevation'] as Map<String, dynamic>;
    for (final e in elevation.entries) {
      if (e.value is num) {
        expected['elevation${cap(e.key)}'] = dbl(e.value as num);
      }
    }
    for (final entry in {
      'breakpoints': 'breakpoint',
      'geometry': 'geometry',
      'horizon': 'horizon',
    }.entries) {
      for (final e in (tokens[entry.key] as Map<String, dynamic>).entries) {
        expected['${entry.value}${cap(e.key)}'] = dbl(e.value as num);
      }
    }
    for (final e
        in (tokens['typographyRoles'] as Map<String, dynamic>).entries) {
      final role = e.value as Map<String, dynamic>;
      final name = 'type${cap(e.key)}';
      expected['${name}Size'] = dbl(role['size'] as num);
      expected['${name}LineHeight'] = dbl(role['lineHeight'] as num);
      expected['${name}Weight'] = '${role['weight'] as int}';
      expected['${name}Tracking'] = dbl(role['tracking'] as num);
    }
    expected['pillarTintAlpha'] = dbl(
      (tokens['tints'] as Map<String, dynamic>)['pillarAlpha'] as num,
    );
    return expected;
  }

  Map<String, String> dartConstants(String source) {
    final pattern = RegExp(r'^  static const (?:\w+ )?(\w+) = (.+);$');
    final result = <String, String>{};
    for (final line in source.split(RegExp(r'\r?\n'))) {
      final m = pattern.firstMatch(line);
      if (m != null) result[m.group(1)!] = m.group(2)!;
    }
    return result;
  }

  Map<String, String> swiftConstants(String source) {
    final pattern = RegExp(
      r'^ {4}static let (\w+)(?:: [\w]+)? = (.+)$',
    );
    final result = <String, String>{};
    for (final line in source.split(RegExp(r'\r?\n'))) {
      final m = pattern.firstMatch(line);
      if (m != null) result[m.group(1)!] = m.group(2)!;
    }
    return result;
  }

  test('Flutter generated tokens match tokens.json value-for-value', () {
    expect(dartConstants(dartSource), expectedDart());
  });

  test('SwiftUI generated tokens match tokens.json value-for-value', () {
    expect(swiftConstants(swiftSource), expectedSwift());
  });

  test('spacing, radius and motion runtime constants match tokens.json', () {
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
