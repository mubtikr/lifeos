import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Golden comparator with a bounded cross-machine tolerance (Flutter's own
/// documented tolerant-comparator pattern).
///
/// The goldens are rendered with the app's real bundled fonts (Doc 09 v3.6-1).
/// Glyph-edge antialiasing differs by a handful of single pixels between the
/// developer's macOS and the CI macOS runner (observed: 5–68 pixels out of
/// 329,160 ≈ 0.02%), while a real visual regression — copy change, layout
/// shift, token change — touches far more. 0.1% absorbs the renderer noise and
/// still fails every meaningful diff; regenerate with `--update-goldens` after
/// reviewing a legitimate visual change.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final previous = goldenFileComparator;
  if (previous is LocalFileComparator) {
    goldenFileComparator = TolerantGoldenFileComparator(
      previous.basedir.resolve('golden_comparator.dart'),
      precisionTolerance: 0.001,
    );
  }
  await testMain();
}

/// Allows up to [precisionTolerance] (a fraction of pixels) to differ.
class TolerantGoldenFileComparator extends LocalFileComparator {
  /// Creates the comparator; [precisionTolerance] is between 0 and 1.
  TolerantGoldenFileComparator(
    super.testFile, {
    required this.precisionTolerance,
  });

  /// How much of the image may differ before the comparison fails.
  final double precisionTolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    final passed = result.passed || result.diffPercent <= precisionTolerance;
    if (passed) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
