import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_app/today_home_shell.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'health_habits/task304b_support.dart';

/// Deterministic horizon state so the shell tests never touch the prefs
/// plugin or a live clock.
class _FixedHorizon extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() async => PrayerHorizonPopulated(
    const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: DateTime(2026, 12, 12, 14),
      utcOffsetSeconds: 2 * 3600,
    ),
  );
}

Widget _wrap(Widget child) => ProviderScope(
  overrides: [
    prayerHorizonProvider.overrideWith(_FixedHorizon.new),
    regimenStackControllerProvider.overrideWith(
      () => FixedRegimenStackController(emptyRegimenState()),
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
    home: child,
  ),
);

void main() {
  testWidgets('loading state renders shimmer skeletons', (tester) async {
    await tester.pumpWidget(
      _wrap(const TodayHomeShell(state: TodayViewState.loading)),
    );
    expect(find.byType(LoadingShimmer), findsNWidgets(2));
  });

  testWidgets('empty state shows guidance and a primary action', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const TodayHomeShell(state: TodayViewState.empty)),
    );
    expect(find.text('Plan today'), findsOneWidget);
    expect(
      find.text('Nothing scheduled yet — your calendar is clear.'),
      findsOne,
    );
  });

  testWidgets('populated state shows the highlight and CTA', (tester) async {
    await tester.pumpWidget(_wrap(const TodayHomeShell()));
    expect(find.text("Today's Highlight"), findsOneWidget);
    expect(find.text('Enter Laser Mode'), findsOneWidget);
    // TASK-102: the horizon card joins the highlight + next-up cards.
    expect(find.byType(LifeOsCard), findsNWidgets(3));
    // Doc 01 §8-7: at most one Dawn Gold primary CTA per viewport.
    expect(find.byType(LifeOsButton), findsOneWidget);
  });

  testWidgets('offline state shows the cached-data banner', (tester) async {
    await tester.pumpWidget(
      _wrap(const TodayHomeShell(state: TodayViewState.offline)),
    );
    expect(find.text('Offline — showing cached data'), findsOneWidget);
    // The shell owns the cached-mode banner; the card must not duplicate it.
    expect(find.byType(OfflineBanner), findsOneWidget);
  });

  testWidgets('error state shows calm copy and a retry action', (tester) async {
    await tester.pumpWidget(
      _wrap(const TodayHomeShell(state: TodayViewState.error)),
    );
    expect(find.text('Something went wrong.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
