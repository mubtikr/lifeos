import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/filmstrip_view.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/widgets/filmstrip_slot.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'task103b_support.dart';

Widget _wrap(FilmstripState state) => ProviderScope(
  overrides: [filmstripProvider.overrideWith(() => FakeFilmstrip(state))],
  child: MaterialApp(
    theme: LifeOsTheme.build(Brightness.dark),
    locale: const Locale('en'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: const Scaffold(
      body: Padding(
        padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        child: FilmstripView(),
      ),
    ),
  ),
);

void main() {
  testWidgets('loading renders the calm shimmer', (tester) async {
    await tester.pumpWidget(_wrap(const FilmstripLoading()));
    await tester.pump();
    expect(find.byType(LoadingShimmer), findsWidgets);
  });

  testWidgets('empty renders purposeful guidance', (tester) async {
    await tester.pumpWidget(_wrap(const FilmstripEmpty()));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No memories yet. Close each day with one sentence — they gather here.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('populated renders seven day slots', (tester) async {
    final week = sampleWeek();
    await tester.pumpWidget(
      _wrap(FilmstripPopulated(slots: week.slots)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FilmstripSlot), findsNWidgets(7));
    expect(find.text('Finished the parser.'), findsOneWidget);
  });

  testWidgets('offline shows the cached-week banner', (tester) async {
    await tester.pumpWidget(
      _wrap(FilmstripPopulated(slots: sampleWeek().slots, offline: true)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OfflineBanner), findsOneWidget);
  });

  testWidgets('error renders calm copy and a retry', (tester) async {
    await tester.pumpWidget(_wrap(const FilmstripError()));
    await tester.pumpAndSettle();
    expect(find.text("The week didn't load."), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
