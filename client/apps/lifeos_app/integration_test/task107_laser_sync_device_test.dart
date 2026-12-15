// Device walkthrough for TASK-107: the macOS Drift Interceptor Banner
// (Populated/Loading/Empty/Offline/Error in Dark EN, Light EN, Dark RTL AR)
// and the cross-device laser.sync controller, rendered from the app's own
// pixels on Android (Genymotion), iOS Simulator and macOS (Doc 09 Guard 2).
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/focus_shield/application/focus_shield_controller.dart';
import 'package:lifeos_app/features/focus_shield/application/laser_sync_controller.dart';
import 'package:lifeos_app/features/focus_shield/data/laser_sync_gateway.dart';
import 'package:lifeos_app/features/focus_shield/data/native_focus_shield_host.dart';
import 'package:lifeos_app/features/focus_shield/domain/focus_shield_state.dart';
import 'package:lifeos_app/features/focus_shield/domain/laser_sync_event.dart';
import 'package:lifeos_app/features/focus_shield/presentation/drift_banner_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

class _FakeGateway implements LaserSyncGateway {
  @override
  Future<bool> startLaser({String mode = 'standard'}) async => true;
  @override
  Future<bool> completeLaser() async => true;
  @override
  Future<bool> prayerPauseLaser() async => true;
  @override
  Future<bool> fetchPrayerAutoPause() async => true;
  @override
  Future<bool> setPrayerAutoPause(bool enabled) async => enabled;
  @override
  Future<void> setPrayerAutoPauseLocation({
    required double latitude,
    required double longitude,
    required int utcOffsetSeconds,
  }) async {}

  @override
  Future<DriftContext> fetchDriftContext() async => const DriftContext(
    highlightIncomplete: true,
    highlightTitle: 'Ship cross-device laser sync',
    antiVisionExcerpt: 'A doomed Tuesday scrolling feeds instead of shipping.',
  );
}

class _FakeHost implements FocusShieldHost {
  int applied = 0;
  int cleared = 0;
  @override
  Future<bool> requestAuthorization() async => true;
  @override
  Future<bool> applyShield({
    required List<String> bundleIds,
    required List<String> domains,
    required String mode,
  }) async {
    applied += 1;
    return true;
  }

  @override
  Future<bool> clearShield() async {
    cleared += 1;
    return true;
  }

  @override
  Future<bool> grantEmergencyPass({
    required int minutes,
    required String reason,
  }) async => true;
  @override
  Future<List<String>> drainPendingBypassRequests() async => const [];
  @override
  Future<bool> presentShieldSelectionPicker() async => true;
}

Future<void> _settle(WidgetTester tester, [int frames = 16]) async {
  for (var i = 0; i < frames; i += 1) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _capture(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final directory = Directory('${Directory.systemTemp.path}/task107_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK107_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK107_B64 $name ${offset ~/ chunk} ${encoded.substring(offset, end)}',
    );
  }
  print('TASK107_B64_END $name');
}

Widget _app({
  required Widget home,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    key: UniqueKey(),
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: EdgeInsets.zero,
            viewPadding: EdgeInsets.zero,
            viewInsets: EdgeInsets.zero,
          ),
          child: child!,
        ),
        home: home,
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
}

const _context = DriftContext(
  highlightIncomplete: true,
  highlightTitle: 'Ship cross-device laser sync',
  antiVisionExcerpt:
      'A doomed Tuesday scrolling feeds instead of shipping the thing.',
);

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required DriftBannerPhase phase,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) async {
  tester.view
    ..physicalSize = const Size(360, 384)
    ..devicePixelRatio = 1;
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      brightness: brightness,
      locale: locale,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: DriftBannerView(
            phase: phase,
            driftContext:
                phase == DriftBannerPhase.populated ||
                    phase == DriftBannerPhase.offline
                ? _context
                : null,
            onResume: () {},
            onPrimaryAction: () {},
            onRetry: () {},
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
  await _capture(name);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final variants = <String, (Brightness, Locale)>{
    'dark_en': (Brightness.dark, const Locale('en')),
    'light_en': (Brightness.light, const Locale('en')),
    'dark_rtl_ar': (Brightness.dark, const Locale('ar')),
  };
  final phases = <String, DriftBannerPhase>{
    'populated': DriftBannerPhase.populated,
    'loading': DriftBannerPhase.loading,
    'empty': DriftBannerPhase.empty,
    'offline': DriftBannerPhase.offline,
    'error': DriftBannerPhase.error,
  };
  for (final phaseEntry in phases.entries) {
    for (final variantEntry in variants.entries) {
      testWidgets('drift ${phaseEntry.key}_${variantEntry.key}', (
        tester,
      ) async {
        await _render(
          tester,
          name: 'drift_${phaseEntry.key}_${variantEntry.key}',
          phase: phaseEntry.value,
          brightness: variantEntry.value.$1,
          locale: variantEntry.value.$2,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets('laser.sync envelope converges the Focus Shield', (tester) async {
    final host = _FakeHost();
    final container = ProviderContainer(
      overrides: [
        laserSyncGatewayProvider.overrideWithValue(_FakeGateway()),
        focusShieldHostProvider.overrideWithValue(host),
        focusShieldSupportedProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);
    final sync = container.read(laserSyncControllerProvider.notifier);
    await sync.handleRemoteEvent(
      const LaserSyncEvent(sessionId: 's-1', active: true, mode: 'standard'),
    );
    expect(host.applied, 1);
    expect(
      container.read(focusShieldControllerProvider),
      isA<FocusShieldShielding>(),
    );
    await sync.handleRemoteEvent(
      const LaserSyncEvent(
        sessionId: 's-1',
        active: false,
        mode: 'standard',
        pauseKind: 'prayer',
      ),
    );
    expect(host.cleared, 1);
    expect(
      container.read(laserSyncControllerProvider),
      isA<LaserSyncPausedForPrayer>(),
    );
  });
}
