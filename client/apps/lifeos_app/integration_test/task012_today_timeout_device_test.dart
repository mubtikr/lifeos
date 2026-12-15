// The host reassembles the PNGs from stdout; print() is the only channel that
// is not throttled on device.
// ignore_for_file: avoid_print

// Device walkthrough for TASK-012: the secure-storage round-trip on this
// platform (real Keychain/Keystore) and Today Home's timeout → calm Error face
// with 1-tap Retry, plus Populated and Offline faces, captured from the app's
// own rendered pixels on Android (Genymotion), iOS Simulator and macOS.
//
// Prayer times are a fixed snapshot so the run needs no backend; everything
// else is the real app: real storage plugin, real tokens, real fonts, real
// widgets.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/today_cache_store.dart';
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
  final directory = Directory('${Directory.systemTemp.path}/task012_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK012_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK012_B64 $name ${offset ~/ chunk} ${encoded.substring(offset, end)}',
    );
  }
  print('TASK012_B64_END $name');
}

Widget _app(
  List<Override> overrides, {
  Brightness brightness = Brightness.dark,
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      prayerHorizonProvider.overrideWith(_StaticHorizon.new),
      ...overrides,
    ],
    child: RepaintBoundary(
      key: _rootKey,
      child: MaterialApp(
        theme: LifeOsTheme.build(brightness),
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: TodayScreen(now: fixtureNow)),
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('storage: auth tokens round-trip through the platform Keychain', (
    tester,
  ) async {
    final watch = Stopwatch()..start();
    // A per-run service name keeps the probe isolated from the app's own
    // items, so re-running on an ad-hoc macOS build never reuses an item
    // written by a previous build's code signature.
    final service = 'task012_probe_${DateTime.now().microsecondsSinceEpoch}';
    final probe = FlutterSecureStorage(
      iOptions: IOSOptions(
        accountName: service,
        accessibility: KeychainAccessibility.first_unlock,
      ),
      mOptions: MacOsOptions(
        accountName: service,
        accessibility: KeychainAccessibility.first_unlock,
        usesDataProtectionKeychain: false,
      ),
    );
    final session = AuthSession(storage: probe, legacyStorage: probe);
    const tokens = AuthTokens(
      accessToken: 'task012-access',
      refreshToken: 'task012-refresh',
    );
    await session.save(tokens);
    final read = await session.read();
    final firstId = await session.deviceId();
    final secondId = await session.deviceId();
    final secret = await session.createSecret('task012.secret');
    final secretRead = await session.readSecret('task012.secret');
    await session.readSecret('task012.secret'); // second read is silent
    await session.clear();
    final cleared = await session.read();
    await probe.deleteAll();
    print(
      'TASK012_KEYCHAIN platform=${Platform.operatingSystem} '
      'access=${read?.accessToken} refresh=${read?.refreshToken} '
      'deviceStable=${firstId == secondId} secretOk=${secret == secretRead} '
      'cleared=${cleared == null} elapsed=${watch.elapsedMilliseconds}ms',
    );
    expect(read?.accessToken, 'task012-access');
    expect(read?.refreshToken, 'task012-refresh');
    expect(firstId, secondId);
    expect(secret, secretRead);
    expect(cleared, isNull);
  });

  testWidgets(
    'Today: a hung cache read lands on the calm Error face with Retry',
    (
      tester,
    ) async {
      _rootKey = GlobalKey();
      final db = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final hanging = ScopedCacheStore(db, () => Completer<String>().future);
      await tester.pumpWidget(
        _app([
          scopedCacheStoreProvider.overrideWith((ref) async => hanging),
        ]),
      );
      await _settle(tester, 4);
      expect(find.byType(LoadingShimmer), findsWidgets);
      await _capture('today-00-loading-shimmer');

      // The 5 s guard elapses on real timers → calm error face, no spinner.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 6)),
      );
      await _settle(tester, 6);
      expect(
        find.text("We couldn't load your day. Try again."),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      await _capture('today-01-error-timeout');

      // 1-tap Retry re-enters loading, then settles on the error face again.
      await tester.tap(find.text('Retry'));
      await _settle(tester, 2);
      expect(find.byType(LoadingShimmer), findsWidgets);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 6)),
      );
      await _settle(tester, 6);
      expect(find.text('Retry'), findsOneWidget);
      await _capture('today-02-error-after-retry');
    },
  );

  testWidgets('Today: a reachable cache renders the Populated face', (
    tester,
  ) async {
    _rootKey = GlobalKey();
    final store = await memoryScopedStore();
    await TodayCacheStore(store).writeHighlight(sampleHighlight());
    await tester.pumpWidget(
      _app([
        scopedCacheStoreProvider.overrideWith((ref) async => store),
      ]),
    );
    await _settle(tester);
    expect(find.byType(LoadingShimmer), findsNothing);
    expect(find.text('Ship the Today Home'), findsOneWidget);
    await _capture('today-03-populated');
  });

  testWidgets('Today: the Offline face keeps the saved day and the banner', (
    tester,
  ) async {
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app([
        todayHomeProvider.overrideWith(
          () => FakeTodayHome(TodayHomeOffline(highlight: sampleHighlight())),
        ),
      ]),
    );
    await _settle(tester);
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(
      find.text("Showing your saved day. It syncs when you're back online."),
      findsOneWidget,
    );
    await _capture('today-04-offline');
  });
}
