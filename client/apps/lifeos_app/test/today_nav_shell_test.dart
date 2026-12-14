import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:lifeos_app/features/today/presentation/widgets/quick_capture_fab.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'task103b_support.dart';

Widget _wrap() => ProviderScope(
  overrides: [
    todayHomeProvider.overrideWith(() => FakeTodayHome(samplePopulatedDay())),
    prayerHorizonProvider.overrideWith(FixedHorizon.new),
    filmstripProvider.overrideWith(() => FakeFilmstrip(const FilmstripEmpty())),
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

  testWidgets('reserved tabs show the calm placeholder', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horizon'));
    await tester.pumpAndSettle();
    expect(
      find.text('This space is reserved — its module ships in a later task.'),
      findsOneWidget,
    );
  });

  testWidgets('the FAB opens the quick-capture menu', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.byType(QuickCaptureFab), findsOneWidget);
    await tester.tap(find.byType(QuickCaptureFab));
    await tester.pumpAndSettle();
    expect(find.text('Quick capture'), findsOneWidget);
    expect(find.text('Add memory moment'), findsOneWidget);
    // Memory and (since TASK-104) Laser have live handlers; expense and
    // voice still wait for their modules.
    expect(find.text('Start laser session'), findsOneWidget);
    expect(find.text('Arrives with its module'), findsNWidgets(2));
  });
}
