// Generates packages/design-tokens/swift/LifeOSTokens.swift
// from tokens.json. Run: dart run packages/design-tokens/generate_swift.dart
import 'dart:convert';
import 'dart:io';

const _header = '''
// GENERATED FILE — do not edit by hand.
// Source: packages/design-tokens/tokens.json
// Regenerate: dart run packages/design-tokens/generate_swift.dart
''';

String _className(String key) => key[0].toUpperCase() + key.substring(1);

String _hex(String value) => '0x${value.replaceFirst('#', '').toUpperCase()}';

void main() {
  final script = File.fromUri(Platform.script).parent;
  final tokens = jsonDecode(
    File('${script.path}/tokens.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final out = StringBuffer(_header)
    ..writeln('import SwiftUI')
    ..writeln()
    ..writeln(
      '/// Doc 01 §3 "Obsidian Sanctuary + Dawn Gold" design tokens for the',
    )
    ..writeln(
      '/// native SwiftUI surfaces: WidgetKit, Dynamic Island Live Activity and',
    )
    ..writeln('/// the Focus Shield extension (Doc 01 §7, Doc 07 §1.7).')
    ..writeln('enum LifeOSTokens {');

  for (final section in ['surfaces', 'text']) {
    final map = tokens[section] as Map<String, dynamic>;
    map.forEach((name, modes) {
      final m = modes as Map<String, dynamic>;
      out
        ..writeln(
          '    static let ${section}${_className(name)}Dark = '
          'Color(hex: ${_hex(m['dark'] as String)})',
        )
        ..writeln(
          '    static let ${section}${_className(name)}Light = '
          'Color(hex: ${_hex(m['light'] as String)})',
        );
    });
  }
  (tokens['pillars'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let pillar${_className(name)} = '
      'Color(hex: ${_hex(value as String)})',
    );
  });
  (tokens['status'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let status${_className(name)} = '
      'Color(hex: ${_hex(value as String)})',
    );
  });
  (tokens['spacing'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let space${_className(name)}: CGFloat = '
      '${(value as num).toDouble()}',
    );
  });
  (tokens['radius'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let radius${_className(name)}: CGFloat = '
      '${(value as num).toDouble()}',
    );
  });
  final drift = tokens['driftBanner'] as Map<String, dynamic>;
  out
    ..writeln(
      '    static let driftBannerWidth: CGFloat = '
      '${(drift['width'] as num).toDouble()}',
    )
    ..writeln(
      '    static let driftBannerHeight: CGFloat = '
      '${(drift['height'] as num).toDouble()}',
    )
    ..writeln(
      '    static let driftBannerBorderAlpha: Double = '
      '${(drift['borderAlpha'] as num).toDouble()}',
    );
  final motion = tokens['motion'] as Map<String, dynamic>;
  out
    ..writeln(
      '    static let motionStandardMs: Double = ${motion['standardMs']}',
    )
    ..writeln('    static let motionMaxMs: Double = ${motion['maxMs']}')
    ..writeln(
      '    static let springResponse: Double = '
      '${(motion['springResponse'] as num).toDouble()}',
    )
    ..writeln(
      '    static let springDampingFraction: Double = '
      '${(motion['springDampingFraction'] as num).toDouble()}',
    )
    ..writeln(
      '    static let pillarTintAlpha: Double = '
      '${(tokens['tints'] as Map<String, dynamic>)['pillarAlpha']}',
    )
    ..writeln('}')
    ..writeln()
    ..writeln('extension Color {')
    ..writeln(
      '    /// Token hex initializer (0xRRGGBB, Doc 01 §8-1: tokens only).',
    )
    ..writeln('    init(hex: UInt32) {')
    ..writeln('        self.init(')
    ..writeln('            red: Double((hex >> 16) & 0xFF) / 255,')
    ..writeln('            green: Double((hex >> 8) & 0xFF) / 255,')
    ..writeln('            blue: Double(hex & 0xFF) / 255')
    ..writeln('        )')
    ..writeln('    }')
    ..writeln('}');

  final target = File('${script.path}/swift/LifeOSTokens.swift');
  target.parent.createSync(recursive: true);
  target.writeAsStringSync(out.toString());
  stdout.writeln('Wrote ${target.path}');
}
