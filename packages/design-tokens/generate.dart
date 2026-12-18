// Generates client/packages/lifeos_ui/lib/src/generated/lifeos_tokens.dart
// from tokens.json. Run: dart run packages/design-tokens/generate.dart
import 'dart:convert';
import 'dart:io';

const _header = '''
// GENERATED FILE — do not edit by hand.
// Source: packages/design-tokens/tokens.json
// Regenerate: dart run packages/design-tokens/generate.dart
// ignore_for_file: lines_longer_than_80_chars
''';

/// Sections whose entries carry a `{dark, light}` pair.
const _dualColorSections = [
  'surfaces',
  'text',
  'focus',
  'destructive',
  'statusText',
  'pillarInk',
];

/// Sections whose entries are a single brand hex.
const _singleColorSections = {'pillars': 'pillar', 'status': 'status'};

String _className(String key) => key[0].toUpperCase() + key.substring(1);

String _hex(String value) => '0xFF${value.replaceFirst('#', '').toUpperCase()}';

String _num(num value) => value.toDouble().toString();

void main() {
  final script = File.fromUri(Platform.script).parent;
  final tokens = jsonDecode(
    File('${script.path}/tokens.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final out = StringBuffer(_header)
    ..writeln("import 'dart:ui';")
    ..writeln("import 'package:flutter/animation.dart';")
    ..writeln()
    ..writeln('/// Doc 01 §3 "Obsidian Sanctuary + Dawn Gold" design tokens.')
    ..writeln('abstract final class LifeOSTokens {');

  for (final section in _dualColorSections) {
    final map = tokens[section] as Map<String, dynamic>;
    map.forEach((name, modes) {
      final m = modes as Map<String, dynamic>;
      out
        ..writeln(
          '  static const Color ${section}${_className(name)}Dark = Color(${_hex(m['dark'] as String)});',
        )
        ..writeln(
          '  static const Color ${section}${_className(name)}Light = Color(${_hex(m['light'] as String)});',
        );
    });
  }
  for (final entry in _singleColorSections.entries) {
    (tokens[entry.key] as Map<String, dynamic>).forEach((name, value) {
      out.writeln(
        '  static const Color ${entry.value}${_className(name)} = Color(${_hex(value as String)});',
      );
    });
  }
  (tokens['spacing'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const double space${_className(name)} = ${_num(value as num)};',
    );
  });
  (tokens['radius'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const double radius${_className(name)} = ${_num(value as num)};',
    );
  });
  // Doc 01 §4: the two-family stack (Inter + Arabic counterpart) is a token so
  // no widget hardcodes a family name (Doc 01 §8-1).
  final typography = tokens['typography'] as Map<String, dynamic>;
  typography.forEach((name, value) {
    if (value is num) {
      out.writeln(
        '  static const double typography${_className(name)} = ${_num(value)};',
      );
    } else {
      out.writeln(
        "  static const String typography${_className(name)} = '$value';",
      );
    }
  });
  final drift = tokens['driftBanner'] as Map<String, dynamic>;
  out
    ..writeln(
      '  static const double driftBannerWidth = ${_num(drift['width'] as num)};',
    )
    ..writeln(
      '  static const double driftBannerHeight = ${_num(drift['height'] as num)};',
    )
    ..writeln(
      '  static const double driftBannerBorderAlpha = ${_num(drift['borderAlpha'] as num)};',
    );
  final motion = tokens['motion'] as Map<String, dynamic>;
  out
    ..writeln(
      '  static const Duration motionFast = Duration(milliseconds: ${motion['fastMs']});',
    )
    ..writeln(
      '  static const Duration motionStandard = Duration(milliseconds: ${motion['standardMs']});',
    )
    ..writeln(
      '  static const Duration motionSlow = Duration(milliseconds: ${motion['slowMs']});',
    )
    ..writeln(
      '  static const Duration motionMax = Duration(milliseconds: ${motion['maxMs']});',
    )
    ..writeln(
      '  static const Duration motionShimmer = Duration(milliseconds: ${motion['shimmerMs']});',
    )
    ..writeln(
      '  static const double springResponse = ${_num(motion['springResponse'] as num)};',
    )
    ..writeln(
      '  static const double springDampingFraction = ${_num(motion['springDampingFraction'] as num)};',
    );
  final curves = tokens['motionCurves'] as Map<String, dynamic>;
  curves.forEach((name, points) {
    final p = (points as List<dynamic>).map((v) => _num(v as num)).join(', ');
    out.writeln(
      '  static const Cubic motionCurve${_className(name)} = Cubic($p);',
    );
  });
  (tokens['opacity'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const double opacity${_className(name)} = ${_num(value as num)};',
    );
  });
  final elevation = tokens['elevation'] as Map<String, dynamic>;
  out.writeln(
    '  static const Color elevationShadow = Color(${_hex(elevation['shadow'] as String)});',
  );
  for (final entry in elevation.entries) {
    if (entry.value is num) {
      out.writeln(
        '  static const double elevation${_className(entry.key)} = ${_num(entry.value as num)};',
      );
    }
  }
  (tokens['breakpoints'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const double breakpoint${_className(name)} = ${_num(value as num)};',
    );
  });
  (tokens['geometry'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const double geometry${_className(name)} = ${_num(value as num)};',
    );
  });
  (tokens['horizon'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const double horizon${_className(name)} = ${_num(value as num)};',
    );
  });
  final roles = tokens['typographyRoles'] as Map<String, dynamic>;
  roles.forEach((name, role) {
    final r = role as Map<String, dynamic>;
    final cap = _className(name);
    out
      ..writeln(
        '  static const double type${cap}Size = ${_num(r['size'] as num)};',
      )
      ..writeln(
        '  static const double type${cap}LineHeight = ${_num(r['lineHeight'] as num)};',
      )
      ..writeln('  static const int type${cap}Weight = ${r['weight']};')
      ..writeln(
        '  static const double type${cap}Tracking = ${_num(r['tracking'] as num)};',
      );
  });
  out.writeln(
    '  static const double pillarTintAlpha = ${(tokens['tints'] as Map<String, dynamic>)['pillarAlpha']};',
  );
  out.writeln('}');

  final target = File(
    '${script.path}/../../client/packages/lifeos_ui/lib/src/generated/lifeos_tokens.dart',
  );
  target.parent.createSync(recursive: true);
  target.writeAsStringSync(out.toString());
  stdout.writeln('Wrote ${target.path}');
}
