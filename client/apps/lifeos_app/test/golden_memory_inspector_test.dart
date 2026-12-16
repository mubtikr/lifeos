@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/settings/memory_inspector/application/memory_inspector_controller.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/memory_inspector_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'memory_inspector/memory_support.dart';

class _Scene {
  const _Scene(this.name, this.state, {this.height = 900});

  final String name;
  final MemoryInspectorState state;
  final double height;
}

void main() {
  setUpAll(loadAppFonts);

  final scenes = <_Scene>[
    _Scene('populated', samplePopulated(), height: 1900),
    const _Scene('loading', MemoryInspectorLoading()),
    _Scene('empty', sampleEmpty()),
    _Scene('search_empty', sampleNoResults()),
    _Scene('offline', sampleOffline(), height: 1900),
    const _Scene('error', MemoryInspectorError()),
  ];

  Future<void> expectScene(
    WidgetTester tester,
    GoldenVariant variant,
    _Scene scene,
  ) async {
    applyVariant(tester, variant, surface: Size(390, scene.height));
    await tester.pumpWidget(
      goldenApp(
        home: const MemoryInspectorScreen(),
        variant: variant,
        overrides: [
          memoryInspectorControllerProvider.overrideWith(
            () => FixedMemoryInspectorController(scene.state),
          ),
        ],
      ),
    );
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        'goldens/memory_inspector_${scene.name}_${variant.name}.png',
      ),
    );
  }

  for (final variant in goldenVariants) {
    for (final scene in scenes) {
      testWidgets(
        'golden memory_inspector_${scene.name}_${variant.name}',
        (tester) => expectScene(tester, variant, scene),
      );
    }
  }
}
