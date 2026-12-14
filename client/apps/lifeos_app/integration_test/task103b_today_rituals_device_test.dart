// The host reassembles fabricated PNGs from stdout; print() is the only
// channel that is not throttled on device.
// ignore_for_file: avoid_print

// Device walkthrough for TASK-103B: Today Home's four cards, the Morning and
// Evening rituals, the Weekly Memory Filmstrip, the shell and the Quick-Capture
// menu — rendered from the app's own pixels on Android (Genymotion), iOS
// Simulator and macOS (Doc 09 Guard 2).
//
// Auth/back-end are stubbed through provider overrides so the run needs no
// server; everything visual is the real app: real tokens, real fonts, real
// widgets.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/features/memory_filmstrip/presentation/filmstrip_view.dart';
import 'package:lifeos_app/features/rituals/application/evening_ritual_controller.dart';
import 'package:lifeos_app/features/rituals/presentation/evening_ritual_sheet.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/domain/highlight.dart';
import 'package:lifeos_app/features/today/presentation/today_nav_shell.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../test/task103b_support.dart';

class _StaticHorizon extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() async => PrayerHorizonPopulated(
    const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: DateTime(2026, 12, 12, 14),
      utcOffsetSeconds: 2 * 3600,
    ),
  );
}

GlobalKey _rootKey = GlobalKey();

Future<void> _settle(WidgetTester tester, [int frames = 20]) async {
  for (var i = 0; i < frames; i += 1) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _capture(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final directory = Directory('${Directory.systemTemp.path}/task103b_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK103B_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK103B_B64 $name ${offset ~/ chunk} ${encoded.substring(offset, end)}',
    );
  }
  print('TASK103B_B64_END $name');
}

Widget _app(
  Widget home, {
  required TodayHomeState today,
  FilmstripState filmstrip = const FilmstripEmpty(),
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      todayHomeProvider.overrideWith(() => FakeTodayHome(today)),
      prayerHorizonProvider.overrideWith(_StaticHorizon.new),
      filmstripProvider.overrideWith(() => FakeFilmstrip(filmstrip)),
    ],
    child: RepaintBoundary(
      key: _rootKey,
      child: MaterialApp(
        theme: LifeOsTheme.build(brightness),
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shell: four tabs, four cards, FAB menu', (tester) async {
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        const TodayNavShell(),
        today: sampleDayWithTriage(),
        filmstrip: FilmstripPopulated(slots: sampleWeek().slots),
      ),
    );
    await _settle(tester);
    await _capture('device-00-shell-populated');

    await tester.tap(find.byType(FloatingActionButton));
    await _settle(tester);
    await _capture('device-01-quick-capture');
  });

  testWidgets('Today Home: empty, offline, error', (tester) async {
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        Scaffold(body: TodayScreen(now: fixtureNow)),
        today: const TodayHomeEmpty(),
      ),
    );
    await _settle(tester);
    await _capture('device-02-today-empty');

    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        Scaffold(body: TodayScreen(now: fixtureNow)),
        today: TodayHomeOffline(highlight: sampleHighlight()),
      ),
    );
    await _settle(tester);
    await _capture('device-03-today-offline');

    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        Scaffold(body: TodayScreen(now: fixtureNow)),
        today: const TodayHomeError(),
      ),
    );
    await _settle(tester);
    await _capture('device-04-today-error');
  });

  testWidgets('Arabic RTL + light Today Home', (tester) async {
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        Scaffold(body: TodayScreen(now: fixtureNow)),
        today: sampleDayWithTriage(),
        locale: const Locale('ar'),
      ),
    );
    await _settle(tester);
    await _capture('device-05-today-ar');

    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        Scaffold(body: TodayScreen(now: fixtureNow)),
        today: samplePopulatedDay(),
        brightness: Brightness.light,
      ),
    );
    await _settle(tester);
    await _capture('device-06-today-light');
  });

  testWidgets('Morning ritual: entry, window, confirm', (tester) async {
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        Scaffold(body: TodayScreen(now: fixtureNow)),
        today: const TodayHomeEmpty(),
      ),
    );
    await _settle(tester);
    await tester.tap(find.byType(LifeOsButton));
    await _settle(tester);
    await _capture('device-07-morning-entry');
  });

  testWidgets('Evening Shutdown: outcome, memory, review', (tester) async {
    for (final (name, state) in [
      ('device-08-evening-outcome', const EveningRitualState()),
      (
        'device-09-evening-memory',
        const EveningRitualState(
          step: EveningStep.memory,
          outcome: HighlightOutcome.partial,
          blocker: BlockerTag.distraction,
          sentence: 'Finished half of it, calmly.',
        ),
      ),
      (
        'device-10-evening-review',
        const EveningRitualState(
          step: EveningStep.review,
          outcome: HighlightOutcome.yes,
          sentence: 'The light was perfect all afternoon.',
          energy: 4,
          focus: 5,
        ),
      ),
    ]) {
      _rootKey = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            eveningRitualProvider.overrideWith(
              () => FakeEveningRitual(state),
            ),
            prayerHorizonProvider.overrideWith(_StaticHorizon.new),
          ],
          child: RepaintBoundary(
            key: _rootKey,
            child: MaterialApp(
              theme: LifeOsTheme.build(Brightness.dark),
              locale: const Locale('en'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Align(
                  alignment: AlignmentDirectional.bottomCenter,
                  child: SizedBox(
                    width:
                        tester.view.physicalSize.width /
                        tester.view.devicePixelRatio,
                    child: EveningRitualSheet(initialStep: state.step),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await _settle(tester);
      await _capture(name);
    }
  });

  testWidgets('filmstrip: week of memories', (tester) async {
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Padding(
            padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
            child: FilmstripView(),
          ),
        ),
        today: samplePopulatedDay(),
        filmstrip: FilmstripPopulated(slots: sampleWeek().slots),
      ),
    );
    await _settle(tester);
    await _capture('device-11-filmstrip');
  });
}
