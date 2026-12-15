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

String _className(String key) => key[0].toUpperCase() + key.substring(1);

String _hex(String value) => '0xFF${value.replaceFirst('#', '').toUpperCase()}';

void main() {
  final script = File.fromUri(Platform.script).parent;
  final tokens = jsonDecode(
    File('${script.path}/tokens.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final out = StringBuffer(_header)
    ..writeln("import 'dart:ui';")
    ..writeln()
    ..writeln('/// Doc 01 §3 "Obsidian Sanctuary + Dawn Gold" design tokens.')
    ..writeln('abstract final class LifeOSTokens {');

  for (final section in ['surfaces', 'text']) {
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
  (tokens['pillars'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const Color pillar${_className(name)} = Color(${_hex(value as String)});',
    );
  });
  (tokens['status'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const Color status${_className(name)} = Color(${_hex(value as String)});',
    );
  });
  (tokens['spacing'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const double space${_className(name)} = ${(value as num).toDouble()};',
    );
  });
  (tokens['radius'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '  static const double radius${_className(name)} = ${(value as num).toDouble()};',
    );
  });
  // Doc 01 §4: the two-family stack (Inter + Arabic counterpart) is a token so
  // no widget hardcodes a family name (Doc 01 §8-1).
  (tokens['typography'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      "  static const String typography${_className(name)} = '$value';",
    );
  });
  final drift = tokens['driftBanner'] as Map<String, dynamic>;
  out
    ..writeln(
      '  static const double driftBannerWidth = ${(drift['width'] as num).toDouble()};',
    )
    ..writeln(
      '  static const double driftBannerHeight = ${(drift['height'] as num).toDouble()};',
    )
    ..writeln(
      '  static const double driftBannerBorderAlpha = ${(drift['borderAlpha'] as num).toDouble()};',
    );
  final motion = tokens['motion'] as Map<String, dynamic>;
  out
    ..writeln(
      '  static const Duration motionStandard = Duration(milliseconds: ${motion['standardMs']});',
    )
    ..writeln(
      '  static const Duration motionMax = Duration(milliseconds: ${motion['maxMs']});',
    )
    ..writeln(
      '  static const double springResponse = ${(motion['springResponse'] as num).toDouble()};',
    )
    ..writeln(
      '  static const double springDampingFraction = ${(motion['springDampingFraction'] as num).toDouble()};',
    )
    ..writeln(
      '  static const double pillarTintAlpha = ${(tokens['tints'] as Map<String, dynamic>)['pillarAlpha']};',
    )
    ..writeln('}');

  final target = File(
    '${script.path}/../../client/packages/lifeos_ui/lib/src/generated/lifeos_tokens.dart',
  );
  target.parent.createSync(recursive: true);
  target.writeAsStringSync(out.toString());
  stdout.writeln('Wrote ${target.path}');
}
