// Device walkthrough for TASK-102: the offline prayer engine and the
// Temporal Horizon Strip on Today Home, captured from the app's own rendered
// pixels on Android (Genymotion), iOS Simulator and macOS.
//
// Auth, onboarding-completion and app settings are stubbed so the run needs no
// backend; everything else is the real app: real router, real preferences,
// real pure-Dart engine, real fonts and tokens.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_controller.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_app/main.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SignedInAuthController extends AuthController {
  @override
  Future<AuthState> build() async => const AuthSignedIn();
}

class _FixedSettings extends AppSettings {
  @override
  Future<AppSettingsState> build() async =>
      const AppSettingsState(firstRunComplete: true);
}

class _StaticHorizon extends PrayerHorizon {
  _StaticHorizon(this.value);

  final PrayerHorizonState value;

  @override
  Future<PrayerHorizonState> build() async => value;
}

class _PendingHorizon extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() => Completer<PrayerHorizonState>().future;
}

GlobalKey _rootKey = GlobalKey();

Future<void> _settle(WidgetTester tester, [int frames = 30]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<bool> _waitFor(
  WidgetTester tester,
  Finder finder, [
  int tries = 80,
]) async {
  for (var i = 0; i < tries; i++) {
    if (finder.evaluate().isNotEmpty) return true;
    await tester.pump(const Duration(milliseconds: 200));
  }
  return false;
}

Future<void> _capture(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final directory = Directory('${Directory.systemTemp.path}/task102_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  debugPrint('TASK102_SHOT ${file.path}');
  // The app sandbox disappears when the driver uninstalls the build, so the
  // capture is also streamed in base64 chunks the host reassembles.
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    debugPrint(
      'TASK102_B64 $name ${offset ~/ chunk} ${encoded.substring(offset, end)}',
    );
  }
  debugPrint('TASK102_B64_END $name');
}

Widget _rooted(Widget child, {GlobalKey? key}) =>
    RepaintBoundary(key: key ?? _rootKey, child: child);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('real app: empty → pick city → populated → Arabic → light', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedInAuthController.new),
          lifeOsDatabaseProvider.overrideWith(
            (ref) async => LifeOsDatabase(NativeDatabase.memory()),
          ),
          appSettingsProvider.overrideWith(_FixedSettings.new),
          onboardingCompleteProvider.overrideWith((ref) async => true),
        ],
        child: _rooted(const LifeOsApp()),
      ),
    );
    await _settle(tester, 40);
    final onToday = await _waitFor(tester, find.byType(TemporalHorizonCard));
    expect(onToday, isTrue, reason: 'Today Home should show the horizon card');
    await _capture('device-00-empty');

    await tester.tap(find.text('Choose city'));
    await _settle(tester, 25);
    await _capture('device-01-city-picker');

    await tester.tap(find.text('Damietta'));
    await _settle(tester, 25);
    await _capture('device-02-populated');

    // Switch to Arabic (full RTL) through the real Settings screen.
    await tester.tap(find.byTooltip('Settings').first);
    await _settle(tester, 25);
    // Desktop Settings is a rail + single-section pane; the appearance options
    // are mounted only after selecting that rail category.
    final appearanceRail = find.byKey(
      const ValueKey<String>('settings-rail-appearance'),
    );
    if (appearanceRail.evaluate().isNotEmpty) {
      await tester.tap(appearanceRail);
      await _settle(tester, 10);
    }
    // Theme first (English labels), then the language switch (Arabic labels
    // replace every English one).
    await tester.ensureVisible(find.text('Light'));
    await tester.tap(find.text('Light'));
    await _settle(tester, 20);
    await tester.ensureVisible(find.text('العربية'));
    await tester.tap(find.text('العربية'));
    await _settle(tester, 35);
    // System back (the settings screen sits on go_router's stack).
    await tester.binding.handlePopRoute();
    await _settle(tester);
    await _capture('device-03-populated-light-ar');
  });

  // One case per state: `pumpWidget` inside a single test reuses the engine's
  // retained layer, so `toImage` would capture the previous frame. A fresh
  // test resets the surface.
  final fixedNow = DateTime(2026, 12, 12, 14);
  final snapshot = const OfflinePrayerTimesSource().build(
    city: cityById('damietta')!,
    now: fixedNow,
  );

  Future<void> pumpCard(
    WidgetTester tester,
    PrayerHorizon Function() controller,
    Widget card, {
    bool settle = true,
  }) async {
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prayerHorizonProvider.overrideWith(controller)],
        child: _rooted(
          MaterialApp(
            theme: LifeOsTheme.build(Brightness.dark),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsetsDirectional.all(
                    LifeOSTokens.spaceMd,
                  ),
                  children: [card],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (settle) {
      await _settle(tester, 8);
    } else {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  testWidgets('state: populated', (tester) async {
    await pumpCard(
      tester,
      () => _StaticHorizon(PrayerHorizonPopulated(snapshot)),
      TemporalHorizonCard(now: fixedNow, live: false),
    );
    await _capture('device-state-00-populated');
  });

  testWidgets('state: empty', (tester) async {
    await pumpCard(
      tester,
      () => _StaticHorizon(const PrayerHorizonEmpty()),
      TemporalHorizonCard(now: fixedNow, live: false),
    );
    await _capture('device-state-01-empty');
  });

  testWidgets('state: loading', (tester) async {
    await pumpCard(
      tester,
      _PendingHorizon.new,
      const TemporalHorizonCard(),
      settle: false,
    );
    await _capture('device-state-02-loading');
  });

  testWidgets('state: offline', (tester) async {
    await pumpCard(
      tester,
      () => _StaticHorizon(PrayerHorizonPopulated(snapshot)),
      TemporalHorizonCard(isOffline: true, now: fixedNow, live: false),
    );
    await _capture('device-state-03-offline');
  });

  testWidgets('state: error', (tester) async {
    await pumpCard(
      tester,
      () => _StaticHorizon(
        const PrayerHorizonFailureState(PrayerHorizonFailure.polarDayNight),
      ),
      TemporalHorizonCard(now: fixedNow, live: false),
    );
    await _capture('device-state-04-error');
  });
}
