import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/hero_highlight_card.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'health_habits/task304b_support.dart';
import 'sensory/sensory_support.dart';
import 'supervisor_support.dart';
import 'task103b_support.dart';

/// Every top-level card: the `LifeOsSurface`s plus the hero container.
int _topLevelCards(WidgetTester tester) =>
    find.byType(LifeOsSurface).evaluate().length +
    find.byType(HeroHighlightCard).evaluate().length;

Widget _wrap(TodayHomeState state) => ProviderScope(
  overrides: [
    sensoryGatewayProvider.overrideWithValue(
      FakeSensoryGateway.empty(),
    ),
    todayHomeProvider.overrideWith(() => FakeTodayHome(state)),
    prayerHorizonProvider.overrideWith(FixedHorizon.new),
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
    home: Scaffold(body: TodayScreen(now: fixtureNow)),
  ),
);

void main() {
  testWidgets('loading state renders shimmer skeletons', (tester) async {
    await tester.pumpWidget(_wrap(const TodayHomeLoading()));
    await tester.pump();
    expect(find.byType(LoadingShimmer), findsWidgets);
  });

  testWidgets('empty state shows guidance and a primary action', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const TodayHomeEmpty()));
    await tester.pumpAndSettle();
    expect(
      find.text('Your day is open. Choose one thing worth 60–90 minutes.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(LifeOsButton, 'Plan today'), findsOneWidget);
    expect(_topLevelCards(tester), lessThanOrEqualTo(4));
  });

  testWidgets('populated state shows the highlight and CTA', (tester) async {
    await tester.pumpWidget(_wrap(samplePopulatedDay()));
    await tester.pumpAndSettle();
    expect(find.text("Today's Highlight"), findsOneWidget);
    expect(find.text('Enter Laser Mode'), findsOneWidget);
    expect(find.byType(HeroHighlightCard), findsOneWidget);
    // Horizon card + hero + next-up card.
    expect(_topLevelCards(tester), 3);
    // Doc 01 §8-7: at most one Dawn Gold primary CTA per viewport.
    expect(find.byType(LifeOsButton), findsOneWidget);
  });

  testWidgets('offline state shows the cached-data banner', (tester) async {
    await tester.pumpWidget(_wrap(const TodayHomeOffline()));
    await tester.pumpAndSettle();
    expect(
      find.text("Showing your saved day. It syncs when you're back online."),
      findsOneWidget,
    );
    // The screen owns the cached-mode banner; the horizon card must not
    // duplicate it.
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(_topLevelCards(tester), lessThanOrEqualTo(4));
  });

  testWidgets('error state shows calm copy and a retry action', (tester) async {
    await tester.pumpWidget(_wrap(const TodayHomeError()));
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.text("We couldn't load your day. Try again."), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
