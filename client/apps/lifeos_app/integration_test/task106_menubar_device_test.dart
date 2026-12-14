// Device walkthrough for TASK-106: the 380×520 Menu Bar Popover rendered from
// the app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2), in Dark EN, Light EN and Dark RTL AR (AC2).
//
// The telemetry gateway/native host are stubbed through provider overrides so
// the run needs no server; tokens, fonts, widgets and state switches are the
// real shipped code.
// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/macos_menubar/application/menubar_controller.dart';
import 'package:lifeos_app/features/macos_menubar/data/menubar_providers.dart';
import 'package:lifeos_app/features/macos_menubar/data/native_telemetry_host.dart';
import 'package:lifeos_app/features/macos_menubar/domain/focus_breakdown.dart';
import 'package:lifeos_app/features/macos_menubar/domain/menubar_layout.dart';
import 'package:lifeos_app/features/macos_menubar/presentation/macos_menubar_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

const _summary = MenubarSummary(
  breakdown: FocusBreakdown(
    deepWorkSec: 42 * 60,
    workMaintenanceSec: 18 * 60,
    driftSec: 7 * 60,
    otherSec: 0,
    totalSec: 67 * 60,
  ),
  highlight: HighlightBrief(
    title: 'Ship Shelvo Auth',
    status: 'locked',
    category: 'satisfaction',
  ),
);

class _FakeController extends MenubarController {
  _FakeController(this.value);

  final MenubarState value;

  @override
  Future<MenubarState> build() async => value;
}

class _PendingController extends MenubarController {
  @override
  Future<MenubarState> build() => Completer<MenubarState>().future;
}

class _NoopHost implements NativeTelemetryHost {
  const _NoopHost();

  @override
  Future<int> pendingSessionCount() async => 0;

  @override
  Future<void> updateStatusSnapshot(String statusJson) async {}

  @override
  Future<void> updateSessionToken(String token, String deviceId) async {}

  @override
  Future<void> showMainWindow() async {}
}

Future<void> _settle(WidgetTester tester, [int frames = 20]) async {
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
  final directory = Directory('${Directory.systemTemp.path}/task106_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK106_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK106_B64 $name ${offset ~/ chunk} '
      '${encoded.substring(offset, end)}',
    );
  }
  print('TASK106_B64_END $name');
}

Widget _app({
  required MenubarState? state,
  required bool loading,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      nativeTelemetryHostProvider.overrideWithValue(const _NoopHost()),
      if (loading)
        menubarControllerProvider.overrideWith(_PendingController.new)
      else
        menubarControllerProvider.overrideWith(
          () => _FakeController(state!),
        ),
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
        // The popover panel is a fixed 380×520 macOS surface; the device
        // runner's native notch/home-indicator insets must not consume it.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: EdgeInsets.zero,
            viewPadding: EdgeInsets.zero,
            viewInsets: EdgeInsets.zero,
          ),
          child: child!,
        ),
        home: const MacOsMenubarScreen(),
        debugShowCheckedModeBanner: false,
      ),
    ),
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  MenubarState? state,
  bool loading = false,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) async {
  tester.view
    ..physicalSize = const Size(
      MenubarLayout.popoverWidth,
      MenubarLayout.popoverHeight,
    )
    ..devicePixelRatio = 1;
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      state: state,
      loading: loading,
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  await _capture(name);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const laser = MenubarPopulated(
    summary: _summary,
    laserActive: true,
    elapsedMinutes: 42,
  );
  const normal = MenubarPopulated(
    summary: _summary,
    laserActive: false,
  );

  testWidgets('popover: loading, empty, populated laser', (tester) async {
    await _render(tester, name: 'menubar-00-loading_dark_en', loading: true);
    await _render(
      tester,
      name: 'menubar-01-empty_dark_en',
      state: const MenubarEmpty(),
    );
    await _render(
      tester,
      name: 'menubar-02-populated_laser_dark_en',
      state: laser,
    );
  });

  testWidgets('popover: populated normal, offline, error', (tester) async {
    await _render(
      tester,
      name: 'menubar-03-populated_normal_dark_en',
      state: normal,
    );
    await _render(
      tester,
      name: 'menubar-04-offline_dark_en',
      state: const MenubarOffline(pendingSessions: 10),
    );
    await _render(
      tester,
      name: 'menubar-05-error_dark_en',
      state: const MenubarError(),
    );
  });

  testWidgets('popover: light and RTL Arabic variants', (tester) async {
    await _render(
      tester,
      name: 'menubar-06-populated_laser_light_en',
      state: laser,
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: 'menubar-07-populated_normal_light_en',
      state: normal,
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: 'menubar-08-populated_laser_dark_rtl_ar',
      state: laser,
      locale: const Locale('ar'),
    );
    await _render(
      tester,
      name: 'menubar-09-offline_dark_rtl_ar',
      state: const MenubarOffline(pendingSessions: 10),
      locale: const Locale('ar'),
    );
  });
}
