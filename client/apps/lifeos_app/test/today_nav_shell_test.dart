import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/presentation/horizon_screen.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/pulse/presentation/pulse_hub_screen.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:lifeos_app/features/today/presentation/widgets/quick_capture_fab.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

class _FakeHorizon extends HorizonController {
  @override
  Future<HorizonState> build() async => const HorizonEmpty();
}

Widget _wrap({TargetPlatform? platform}) => ProviderScope(
  overrides: [
    sensoryGatewayProvider.overrideWithValue(
      FakeSensoryGateway.empty(),
    ),
    if (platform != null)
      platformCapabilitiesProvider.overrideWithValue(
        PlatformCapabilities(platform: platform),
      ),
    todayHomeProvider.overrideWith(() => FakeTodayHome(samplePopulatedDay())),
    prayerHorizonProvider.overrideWith(FixedHorizon.new),
    horizonControllerProvider.overrideWith(_FakeHorizon.new),
    filmstripProvider.overrideWith(() => FakeFilmstrip(const FilmstripEmpty())),
    regimenStackControllerProvider.overrideWith(
      () => FixedRegimenStackController(emptyRegimenState()),
    ),
    supervisorProposalsProvider.overrideWith(
      () => FixedSupervisorProposals(const SupervisorProposalsEmpty()),
    ),
  ],
  child: MaterialApp(
    theme: LifeOsTheme.build(Brightness.dark),
    locale: const Locale('en'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: const TodayNavShell(),
  ),
);

void main() {
  testWidgets('the shell carries the four tabs in Doc 01 order', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Horizon'), findsOneWidget);
    expect(find.text('Pulse'), findsOneWidget);
    expect(find.text('Future Self'), findsOneWidget);
    // Exactly one Dawn Gold CTA renders on the Today tab (AC1).
    expect(find.byType(LifeOsButton), findsOneWidget);
  });

  testWidgets('Horizon hosts its screen and Pulse hosts the Life Modules hub', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horizon'));
    await tester.pumpAndSettle();
    // TASK-205B: the Horizon tab now renders the calendar timeline screen.
    expect(find.byType(HorizonScreen), findsOneWidget);
    expect(
      find.text('This space is reserved — its module ships in a later task.'),
      findsNothing,
    );
    await tester.tap(find.text('Pulse'));
    await tester.pumpAndSettle();
    expect(find.byType(PulseHubScreen), findsOneWidget);
    expect(find.text('Life Modules'), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Health & Habits'), findsOneWidget);
    expect(find.text('Deen & Relations'), findsOneWidget);
    expect(find.text('Knowledge Library'), findsOneWidget);
    expect(find.text('Strategy War Room'), findsNothing);
    expect(
      find.text('This space is reserved — its module ships in a later task.'),
      findsNothing,
    );
  });

  testWidgets('desktop Pulse surfaces the Strategy War Room entry', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(platform: TargetPlatform.macOS));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pulse'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(PulseHubScreen), findsOneWidget);
    expect(find.text('Strategy War Room'), findsOneWidget);
  });

  testWidgets('the FAB opens the quick-capture menu', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.byType(QuickCaptureFab), findsOneWidget);
    await tester.tap(find.byType(QuickCaptureFab));
    await tester.pumpAndSettle();
    expect(find.text('Quick capture'), findsOneWidget);
    expect(find.text('Add memory moment'), findsOneWidget);
    // Memory, Expense (manual-entry sheet) and Laser have live handlers;
    // voice still waits for its module.
    expect(find.text('Log expense'), findsOneWidget);
    expect(find.text('Start laser session'), findsOneWidget);
    expect(find.text('Arrives with its module'), findsOneWidget);
  });
}
