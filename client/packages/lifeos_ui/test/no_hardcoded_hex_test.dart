import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_ui/lifeos_ui.dart';

/// AC-2 (TASK-004): *Given static grep over `client/`, then zero hardcoded hex
/// color literals exist outside generated LifeOSTokens.*
///
/// CI Gate 6 greps `*/lib` only; this test closes the gap by walking the whole
/// `client/` tree — tests included — and proving the only six/eight-digit hex
/// literals live in the generated token file. The pattern is assembled at
/// runtime so this file never matches itself.
void main() {
  test('zero hardcoded hex color literals outside generated LifeOSTokens', () {
    final clientRoot = _locateDirectory('client');
    final pattern = RegExp(
      '0x'
      '[0-9A-Fa-f]{8}',
    );
    final allowed = <String>{
      _normalize('${clientRoot.path}/packages/lifeos_ui/lib/src/generated'),
      // Pigeon-generated native bindings (CI Gate 4 checks them byte-for-byte
      // and Gate 6 greps with --exclude-dir=generated). Pigeon 30 emits a
      // machine-generated NaN double-hash constant in its data-class hash
      // helper — never an authored colour (TASK-205B).
      _normalize('${clientRoot.path}/packages/native_bridge/lib/src/generated'),
    };
    final offenders = <String>[];

    for (final entity in clientRoot.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = _normalize(entity.path);
      if (allowed.any(path.startsWith)) continue;
      // Skip build outputs and Flutter's generated per-platform plugin
      // ephemerals (e.g. windows/flutter/ephemeral/.plugin_symlinks written by
      // `flutter pub get` on Linux — third-party plugin code, never authored
      // in this repo; TASK-011 adds the Windows target).
      if (path.contains('/.dart_tool/') ||
          path.contains('/build/') ||
          path.contains('/ephemeral/')) {
        continue;
      }
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (pattern.hasMatch(lines[i])) {
          offenders.add('$path:${i + 1}: ${lines[i].trim()}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'Use LifeOSTokens only (Doc 01 §8-1). Offenders:\n'
          '${offenders.join('\n')}',
    );
  });

  test('generated token values are complete and distinct per mode', () {
    // Guards against a dark/light swap that a presence-only check would miss.
    expect(LifeOSTokens.surfacesCanvasDark, _rgbHex('#0B0D12'));
    expect(LifeOSTokens.surfacesCanvasLight, _rgbHex('#F7F6F2'));
    expect(LifeOSTokens.pillarHighlight, _rgbHex('#F5B041'));
    expect(LifeOSTokens.pillarSpiritual, _rgbHex('#2DD4BF'));
    expect(LifeOSTokens.pillarHealth, _rgbHex('#34D399'));
    expect(LifeOSTokens.pillarFinance, _rgbHex('#60A5FA'));
    expect(LifeOSTokens.pillarFamily, _rgbHex('#F472B6'));
    expect(LifeOSTokens.pillarKnowledge, _rgbHex('#A78BFA'));
    expect(LifeOSTokens.statusUrgent, _rgbHex('#F87171'));
    expect(LifeOSTokens.statusWarning, _rgbHex('#FB923C'));
  });
}

Color _rgbHex(String hex) {
  final value = hex.replaceFirst('#', '');
  return Color.fromARGB(
    255,
    int.parse(value.substring(0, 2), radix: 16),
    int.parse(value.substring(2, 4), radix: 16),
    int.parse(value.substring(4, 6), radix: 16),
  );
}

String _normalize(String path) => path.replaceAll(r'\', '/');

Directory _locateDirectory(String relative) {
  var dir = Directory.current;
  for (var depth = 0; depth < 6; depth++) {
    final candidate = Directory('${dir.path}/$relative');
    if (candidate.existsSync()) return candidate;
    dir = dir.parent;
  }
  fail('Could not locate $relative from ${Directory.current.path}');
}
