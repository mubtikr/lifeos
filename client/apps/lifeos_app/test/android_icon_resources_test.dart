import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// TASK-009 AC 5 (Doc 09 v3.7-3): the shipped Android resources must use the
/// adaptive-icon layers — a transparent foreground mark, the brand-ground
/// background and the monochrome layer — instead of letting the OS mask a
/// filled legacy square into a white circle.
void main() {
  final res = Directory('android/app/src/main/res');

  test('adaptive-icon XML is wired for both launcher variants', () {
    for (final name in ['ic_launcher', 'ic_launcher_round']) {
      final file = File('${res.path}/mipmap-anydpi-v26/$name.xml');
      expect(file.existsSync(), isTrue, reason: '$name.xml missing');
      final xml = file.readAsStringSync();
      expect(xml, contains('@mipmap/ic_launcher_foreground'));
      expect(xml, contains('@color/ic_launcher_background'));
      expect(xml, contains('@mipmap/ic_launcher_monochrome'));
    }
  });

  test(
    'the adaptive foreground keeps a real alpha channel at every density',
    () {
      for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
        final file = File(
          '${res.path}/mipmap-$density/ic_launcher_foreground.png',
        );
        expect(file.existsSync(), isTrue, reason: 'missing $density layer');
        final bytes = file.readAsBytesSync();
        // PNG IHDR: signature(8) + length(4) + "IHDR"(4) + width(4) + height(4)
        // + bit depth(1) => colour type lives at byte 25. 6 = truecolour+alpha.
        expect(
          bytes[25],
          6,
          reason:
              '$density foreground is not RGBA (an opaque square would be '
              'the regression the task fixes)',
        );
      }
    },
  );

  test('the splash ground and Android 12+ splash theme exist', () {
    expect(
      File('${res.path}/values/colors.xml').readAsStringSync(),
      contains('splash_background'),
    );
    final v31 = File('${res.path}/values-v31/styles.xml');
    expect(v31.existsSync(), isTrue);
    expect(v31.readAsStringSync(), contains('windowSplashScreenBackground'));
    expect(v31.readAsStringSync(), contains('windowSplashScreenAnimatedIcon'));
  });
}
