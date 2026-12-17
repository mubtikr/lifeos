@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/presentation/future_self_screen.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:material_ui/material_ui.dart';

import 'future_self/future_self_support.dart';
import 'golden_shared.dart';
import 'task103b_support.dart';

class _Scene {
  const _Scene(
    this.name,
    this.state, {
    this.thread,
    this.height = 844,
  });

  final String name;
  final FutureSelfState state;
  final CoachThreadState? thread;
  final double height;
}

void main() {
  setUpAll(loadAppFonts);

  final cardsThread = CoachThreadState(
    messages: [...sampleThread(), sampleCoachReply()],
  );
  final scenes = <_Scene>[
    _Scene(
      'populated',
      FutureSelfPopulated(snapshot: sampleSnapshot(), thread: const []),
      thread: const CoachThreadState(),
      height: 1500,
    ),
    _Scene(
      'chat_cards',
      FutureSelfPopulated(
        snapshot: sampleSnapshot(),
        thread: cardsThread.messages,
      ),
      thread: cardsThread,
      height: 2300,
    ),
    const _Scene('empty', FutureSelfEmpty(), height: 1000),
    const _Scene('loading', FutureSelfLoading()),
    _Scene(
      'offline',
      FutureSelfOffline(
        snapshot: sampleSnapshot(),
        thread: sampleThread(),
      ),
      thread: CoachThreadState(messages: sampleThread()),
      height: 1700,
    ),
    const _Scene('error', FutureSelfError()),
  ];

  Future<void> expectScene(
    WidgetTester tester,
    GoldenVariant variant,
    _Scene scene,
  ) async {
    applyVariant(tester, variant, surface: Size(390, scene.height));
    await tester.pumpWidget(
      goldenApp(
        home: const FutureSelfScreen(),
        variant: variant,
        overrides: [
          ...futureSelfOverrides(
            state: scene.state,
            thread: scene.thread,
            supervisor: scene.name == 'chat_cards'
                ? sampleCoachSupervisorState()
                : const SupervisorProposalsEmpty(),
          ),
          filmstripProvider.overrideWith(
            () => FakeFilmstrip(
              FilmstripPopulated(slots: sampleWeek().slots),
            ),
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
        'goldens/future_self_${scene.name}_${variant.name}.png',
      ),
    );
  }

  for (final variant in goldenVariants) {
    for (final scene in scenes) {
      testWidgets(
        'golden future_self_${scene.name}_${variant.name}',
        (tester) => expectScene(tester, variant, scene),
      );
    }
  }
}
