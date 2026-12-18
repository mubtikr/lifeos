// Generates packages/design-tokens/swift/LifeOSTokens.swift
// from tokens.json. Run: dart run packages/design-tokens/generate_swift.dart
import 'dart:convert';
import 'dart:io';

const _header = '''
// GENERATED FILE — do not edit by hand.
// Source: packages/design-tokens/tokens.json
// Regenerate: dart run packages/design-tokens/generate_swift.dart
''';

const _dualColorSections = [
  'surfaces',
  'text',
  'focus',
  'destructive',
  'statusText',
  'pillarInk',
];

const _singleColorSections = {'pillars': 'pillar', 'status': 'status'};

String _className(String key) => key[0].toUpperCase() + key.substring(1);

String _hex(String value) => '0x${value.replaceFirst('#', '').toUpperCase()}';

String _num(num value) => value.toDouble().toString();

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

  for (final section in _dualColorSections) {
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
  for (final entry in _singleColorSections.entries) {
    (tokens[entry.key] as Map<String, dynamic>).forEach((name, value) {
      out.writeln(
        '    static let ${entry.value}${_className(name)} = '
        'Color(hex: ${_hex(value as String)})',
      );
    });
  }
  (tokens['spacing'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let space${_className(name)}: CGFloat = ${_num(value as num)}',
    );
  });
  (tokens['radius'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let radius${_className(name)}: CGFloat = ${_num(value as num)}',
    );
  });
  (tokens['typography'] as Map<String, dynamic>).forEach((name, value) {
    if (value is num) {
      out.writeln(
        '    static let typography${_className(name)}: Double = ${_num(value)}',
      );
    }
  });
  final drift = tokens['driftBanner'] as Map<String, dynamic>;
  out
    ..writeln(
      '    static let driftBannerWidth: CGFloat = ${_num(drift['width'] as num)}',
    )
    ..writeln(
      '    static let driftBannerHeight: CGFloat = ${_num(drift['height'] as num)}',
    )
    ..writeln(
      '    static let driftBannerBorderAlpha: Double = ${_num(drift['borderAlpha'] as num)}',
    );
  final motion = tokens['motion'] as Map<String, dynamic>;
  out
    ..writeln(
      '    static let motionFastMs: Double = ${_num(motion['fastMs'] as num)}',
    )
    ..writeln(
      '    static let motionStandardMs: Double = ${_num(motion['standardMs'] as num)}',
    )
    ..writeln(
      '    static let motionSlowMs: Double = ${_num(motion['slowMs'] as num)}',
    )
    ..writeln(
      '    static let motionMaxMs: Double = ${_num(motion['maxMs'] as num)}',
    )
    ..writeln(
      '    static let motionShimmerMs: Double = ${_num(motion['shimmerMs'] as num)}',
    )
    ..writeln(
      '    static let springResponse: Double = ${_num(motion['springResponse'] as num)}',
    )
    ..writeln(
      '    static let springDampingFraction: Double = ${_num(motion['springDampingFraction'] as num)}',
    );
  final curves = tokens['motionCurves'] as Map<String, dynamic>;
  curves.forEach((name, points) {
    final p = (points as List<dynamic>).map((v) => _num(v as num)).toList();
    final cap = _className(name);
    out
      ..writeln('    static let curve${cap}X1: Double = ${p[0]}')
      ..writeln('    static let curve${cap}Y1: Double = ${p[1]}')
      ..writeln('    static let curve${cap}X2: Double = ${p[2]}')
      ..writeln('    static let curve${cap}Y2: Double = ${p[3]}');
  });
  (tokens['opacity'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let opacity${_className(name)}: Double = ${_num(value as num)}',
    );
  });
  final elevation = tokens['elevation'] as Map<String, dynamic>;
  out.writeln(
    '    static let elevationShadow = Color(hex: ${_hex(elevation['shadow'] as String)})',
  );
  for (final entry in elevation.entries) {
    if (entry.value is num) {
      out.writeln(
        '    static let elevation${_className(entry.key)}: Double = ${_num(entry.value as num)}',
      );
    }
  }
  (tokens['breakpoints'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let breakpoint${_className(name)}: CGFloat = ${_num(value as num)}',
    );
  });
  (tokens['geometry'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let geometry${_className(name)}: CGFloat = ${_num(value as num)}',
    );
  });
  (tokens['horizon'] as Map<String, dynamic>).forEach((name, value) {
    out.writeln(
      '    static let horizon${_className(name)}: CGFloat = ${_num(value as num)}',
    );
  });
  final roles = tokens['typographyRoles'] as Map<String, dynamic>;
  roles.forEach((name, role) {
    final r = role as Map<String, dynamic>;
    final cap = _className(name);
    out
      ..writeln(
        '    static let type${cap}Size: CGFloat = ${_num(r['size'] as num)}',
      )
      ..writeln(
        '    static let type${cap}LineHeight: CGFloat = ${_num(r['lineHeight'] as num)}',
      )
      ..writeln('    static let type${cap}Weight: Int = ${r['weight']}')
      ..writeln(
        '    static let type${cap}Tracking: Double = ${_num(r['tracking'] as num)}',
      );
  });
  out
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
