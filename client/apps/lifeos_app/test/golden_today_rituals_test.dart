@Tags(['golden'])
// The recorder pumps twice per scene; a cascade cannot await two futures.
// ignore_for_file: cascade_invocations
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/filmstrip_view.dart';
import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/application/morning_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/presentation/evening_ritual_sheet.dart';
import 'package:lifeos_app/features/rituals/presentation/morning_ritual_sheet.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/quick_capture_fab.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';
import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

/// Every scene renders the six canonical variants (Dark EN, Light EN, Dark
/// RTL AR + their 1.3× Dynamic Type doubles — Doc 01 §8-15/§8-16).
Future<void> _pump(
  WidgetTester tester,
  GoldenVariant variant,
  Widget home, {
  List<Object> overrides = const [],
  Future<void> Function()? act,
  bool settle = true,
}) async {
  applyVariant(tester, variant);
  await tester.pumpWidget(
    goldenApp(variant: variant, overrides: overrides, home: home),
  );
  await tester.pump();
  if (act != null) await act();
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // The shimmer repeats forever; a fixed pump captures one calm frame.
    await tester.pump(const Duration(milliseconds: 350));
  }
}

List<Object> _todayOverrides(TodayHomeState state) => [
  sensoryGatewayProvider.overrideWithValue(FakeSensoryGateway.empty()),
  todayHomeProvider.overrideWith(() => FakeTodayHome(state)),
  prayerHorizonProvider.overrideWith(FixedHorizon.new),
  // Empty regimen stack: Card 4 self-hides so the existing Today scenes
  // render unchanged (TASK-304B plan D18).
  regimenStackControllerProvider.overrideWith(
    () => FixedRegimenStackController(emptyRegimenState()),
  ),
  supervisorProposalsProvider.overrideWith(
    () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
  ),
];

Widget _todayScaffold() => Scaffold(body: TodayScreen(now: fixtureNow));

Widget _sheet(Widget child) => Scaffold(
  body: Align(
    alignment: AlignmentDirectional.bottomCenter,
    // A bottom sheet receives a tight width; the golden harness must too.
    child: SizedBox(width: 390, child: child),
  ),
);

void main() {
  setUpAll(loadAppFonts);

  for (final variant in goldenVariants) {
    // ---- Today Home: all five faces + the triage banner --------------
    final todayScenes = <String, TodayHomeState>{
      'today_loading': const TodayHomeLoading(),
      'today_empty': const TodayHomeEmpty(
        nextUp: [NextUpItem(title: 'Ship the parser', timeLabel: '16:20')],
        pills: ['Read 10 pages'],
      ),
      'today_populated': samplePopulatedDay(),
      'today_triage': sampleDayWithTriage(),
      'today_offline': TodayHomeOffline(highlight: sampleHighlight()),
      'today_error': const TodayHomeError(),
    };
    todayScenes.forEach((name, state) {
      testWidgets('golden ${name}_${variant.name}', (tester) async {
        await _pump(
          tester,
          variant,
          _todayScaffold(),
          overrides: _todayOverrides(state),
          settle: name != 'today_loading',
        );
        await expectLater(
          find.byType(TodayScreen),
          matchesGoldenFile('goldens/task103b_${name}_${variant.name}.png'),
        );
      });
    });

    // ---- Morning Highlight Ritual: entry, window, confirm ------------
    final morningOverrides = <Object>[
      morningRitualProvider.overrideWith(
        () => FakeMorningRitual(
          const MorningRitualState(title: 'Ship the Today Home'),
        ),
      ),
      prayerHorizonProvider.overrideWith(FixedHorizon.new),
    ];
    testWidgets('golden morning_entry_${variant.name}', (tester) async {
      await _pump(
        tester,
        variant,
        _sheet(const MorningRitualSheet()),
        overrides: [
          morningRitualProvider.overrideWith(
            () => FakeMorningRitual(const MorningRitualState()),
          ),
          prayerHorizonProvider.overrideWith(FixedHorizon.new),
        ],
      );
      await expectLater(
        find.byType(MorningRitualSheet),
        matchesGoldenFile('goldens/task103b_morning_entry_${variant.name}.png'),
      );
    });
    testWidgets('golden morning_slot_${variant.name}', (tester) async {
      await _pump(
        tester,
        variant,
        _sheet(const MorningRitualSheet()),
        overrides: morningOverrides,
        act: () async {
          // Locale-independent: the goldens run EN and AR.
          await tester.tap(find.byType(LifeOsButton));
          await tester.pumpAndSettle();
        },
      );
      await expectLater(
        find.byType(MorningRitualSheet),
        matchesGoldenFile('goldens/task103b_morning_slot_${variant.name}.png'),
      );
    });
    testWidgets('golden morning_confirm_${variant.name}', (tester) async {
      await _pump(
        tester,
        variant,
        _sheet(const MorningRitualSheet()),
        overrides: morningOverrides,
        act: () async {
          await tester.tap(find.byType(LifeOsButton));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(LifeOsButton));
          await tester.pumpAndSettle();
        },
      );
      await expectLater(
        find.byType(MorningRitualSheet),
        matchesGoldenFile(
          'goldens/task103b_morning_confirm_${variant.name}.png',
        ),
      );
    });

    // ---- Evening Shutdown: outcome, feelings, memory, review, done ---
    final eveningScenes = <String, EveningRitualState>{
      'evening_outcome': const EveningRitualState(),
      'evening_feelings': const EveningRitualState(
        step: EveningStep.feelings,
        outcome: HighlightOutcome.yes,
      ),
      'evening_memory': const EveningRitualState(
        step: EveningStep.memory,
        outcome: HighlightOutcome.partial,
        blocker: BlockerTag.distraction,
        sentence: 'Finished half of it, calmly.',
      ),
      'evening_review': const EveningRitualState(
        step: EveningStep.review,
        outcome: HighlightOutcome.yes,
        sentence: 'The light was perfect all afternoon.',
        energy: 4,
        focus: 5,
      ),
      'evening_done': const EveningRitualState(
        status: EveningStatus.done,
        step: EveningStep.review,
        outcome: HighlightOutcome.yes,
        sentence: 'The light was perfect all afternoon.',
        energy: 4,
        focus: 5,
      ),
    };
    eveningScenes.forEach((name, state) {
      testWidgets('golden ${name}_${variant.name}', (tester) async {
        await _pump(
          tester,
          variant,
          _sheet(
            EveningRitualSheet(
              initialStep: state.step == EveningStep.outcome
                  ? EveningStep.outcome
                  : state.step,
            ),
          ),
          overrides: [
            eveningRitualProvider.overrideWith(() => FakeEveningRitual(state)),
            prayerHorizonProvider.overrideWith(FixedHorizon.new),
          ],
        );
        await expectLater(
          find.byType(EveningRitualSheet),
          matchesGoldenFile('goldens/task103b_${name}_${variant.name}.png'),
        );
      });
    });

    // ---- Weekly Memory Filmstrip: all four faces --------------------
    final filmstripScenes = <String, FilmstripState>{
      'filmstrip_populated': FilmstripPopulated(slots: sampleWeek().slots),
      'filmstrip_empty': const FilmstripEmpty(),
      'filmstrip_offline': FilmstripPopulated(
        slots: sampleWeek().slots,
        offline: true,
      ),
      'filmstrip_error': const FilmstripError(),
    };
    filmstripScenes.forEach((name, state) {
      testWidgets('golden ${name}_${variant.name}', (tester) async {
        await _pump(
          tester,
          variant,
          const Scaffold(
            body: Padding(
              padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
              child: FilmstripView(),
            ),
          ),
          overrides: [
            filmstripProvider.overrideWith(() => FakeFilmstrip(state)),
          ],
          settle: name != 'filmstrip_loading',
        );
        await expectLater(
          find.byType(FilmstripView),
          matchesGoldenFile('goldens/task103b_${name}_${variant.name}.png'),
        );
      });
    });

    // ---- The shell + the quick-capture menu -------------------------
    testWidgets('golden shell_today_${variant.name}', (tester) async {
      await _pump(
        tester,
        variant,
        const TodayNavShell(),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway.empty(),
          ),
          todayClockProvider.overrideWithValue(DateTime(2026, 12, 18, 9)),
          todayHomeProvider.overrideWith(
            () => FakeTodayHome(samplePopulatedDay()),
          ),
          prayerHorizonProvider.overrideWith(FixedHorizon.new),
          filmstripProvider.overrideWith(
            () => FakeFilmstrip(const FilmstripEmpty()),
          ),
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(emptyRegimenState()),
          ),
          supervisorProposalsProvider.overrideWith(
            () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
          ),
        ],
      );
      await expectLater(
        find.byType(TodayNavShell),
        matchesGoldenFile('goldens/task103b_shell_today_${variant.name}.png'),
      );
    });

    testWidgets('golden quick_capture_${variant.name}', (tester) async {
      await _pump(
        tester,
        variant,
        _sheet(const QuickCaptureSheet()),
        overrides: [
          eveningRitualProvider.overrideWith(
            () => FakeEveningRitual(const EveningRitualState()),
          ),
          prayerHorizonProvider.overrideWith(FixedHorizon.new),
        ],
      );
      await expectLater(
        find.byType(QuickCaptureSheet),
        matchesGoldenFile('goldens/task103b_quick_capture_${variant.name}.png'),
      );
    });
  }
}
