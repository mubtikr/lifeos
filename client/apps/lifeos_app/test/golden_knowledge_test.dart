@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/knowledge/application/knowledge_controller.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'knowledge/knowledge_support.dart';

class _Scene {
  const _Scene(
    this.name,
    this.state, {
    this.tab,
    this.search = const AcquireSearchIdle(),
    this.height = 1700,
  });

  final String name;
  final KnowledgeLibraryState state;
  final KnowledgeTab? tab;
  final AcquireSearchState search;
  final double height;
}

void main() {
  setUpAll(loadAppFonts);

  final scenes = <_Scene>[
    const _Scene('owned_loading', KnowledgeLibraryLoading(), height: 900),
    const _Scene(
      'owned_empty',
      KnowledgeLibraryPopulated(
        items: [],
        subscriptions: [],
        experiments: [],
      ),
      height: 900,
    ),
    _Scene('owned_populated', samplePopulated(), height: 1200),
    const _Scene(
      'subs_loading',
      KnowledgeLibraryLoading(),
      tab: KnowledgeTab.activeSubscriptions,
      height: 900,
    ),
    const _Scene(
      'subs_empty',
      KnowledgeLibraryPopulated(
        items: [],
        subscriptions: [],
        experiments: [],
      ),
      tab: KnowledgeTab.activeSubscriptions,
      height: 900,
    ),
    _Scene(
      'subs_populated',
      samplePopulated(),
      tab: KnowledgeTab.activeSubscriptions,
      height: 1750,
    ),
    _Scene(
      'value_idle',
      samplePopulated(),
      tab: KnowledgeTab.valueSearch,
      height: 900,
    ),
    _Scene(
      'value_searching',
      samplePopulated(),
      tab: KnowledgeTab.valueSearch,
      search: const AcquireSearchLoading(),
      height: 900,
    ),
    _Scene(
      'value_populated',
      samplePopulated(),
      tab: KnowledgeTab.valueSearch,
      search: AcquireSearchReady(sampleRoi()),
      height: 1650,
    ),
    _Scene(
      'value_error',
      samplePopulated(),
      tab: KnowledgeTab.valueSearch,
      search: const AcquireSearchError(),
      height: 900,
    ),
    const _Scene('shell_error', KnowledgeLibraryError(), height: 900),
    _Scene('shell_offline', sampleOffline(), height: 1200),
  ];

  Future<void> expectScene(
    WidgetTester tester,
    GoldenVariant variant,
    _Scene scene,
  ) async {
    applyVariant(tester, variant, surface: Size(390, scene.height));
    await tester.pumpWidget(
      goldenApp(
        home: const KnowledgeDeepViewScreen(),
        variant: variant,
        overrides: [
          knowledgeLibraryControllerProvider.overrideWith(
            () => FixedKnowledgeLibraryController(scene.state),
          ),
          acquireSearchControllerProvider.overrideWithValue(scene.search),
          knowledgeNowProvider.overrideWithValue(sampleToday()),
        ],
      ),
    );
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    final tab = scene.tab;
    if (tab != null) {
      await tester.tap(
        find.byKey(ValueKey<String>('knowledge-tab-${tab.name}')),
      );
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/knowledge_${scene.name}_${variant.name}.png'),
    );
  }

  for (final variant in goldenVariants) {
    for (final scene in scenes) {
      testWidgets(
        'golden knowledge_${scene.name}_${variant.name}',
        (
          tester,
        ) => expectScene(tester, variant, scene),
      );
    }
  }
}
