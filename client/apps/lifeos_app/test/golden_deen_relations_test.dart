@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/deen_relations_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'sensory/sensory_support.dart';
import 'spiritual_relations/task401_support.dart';

void main() {
  setUpAll(loadAppFonts);

  final scenes = <String, DeenRelationsState>{
    'populated': samplePopulated(),
    'loading': const DeenRelationsLoading(),
    'empty': const DeenRelationsEmpty(),
    'error': const DeenRelationsError(),
    'offline': sampleOffline(),
    'zakat_report': samplePopulated(zakatReport: sampleZakatReport()),
  };

  Future<void> expectScene(
    WidgetTester tester,
    GoldenVariant variant,
    String scene,
    DeenRelationsState state,
  ) async {
    applyVariant(tester, variant, surface: const Size(390, 1950));
    await tester.pumpWidget(
      goldenApp(
        home: const DeenRelationsScreen(),
        variant: variant,
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway.empty(),
          ),
          deenRelationsControllerProvider.overrideWith(
            () => FixedDeenRelationsController(state),
          ),
        ],
      ),
    );
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/deen_relations_${scene}_${variant.name}.png'),
    );
  }

  for (final variant in goldenVariants) {
    for (final entry in scenes.entries) {
      testWidgets(
        'golden deen_relations_${entry.key}_${variant.name}',
        (tester) => expectScene(tester, variant, entry.key, entry.value),
      );
    }
  }
}
