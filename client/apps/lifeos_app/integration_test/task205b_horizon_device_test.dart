// Device walkthrough for TASK-205B: the Horizon Tab (unified calendar +
// ClickUp timeline) rendered from the app's own pixels on Android
// (Genymotion), iOS Simulator and macOS (Doc 09 Guard 2), in Dark EN,
// Light EN and Dark RTL AR, covering all five states plus the connect sheet.
//
// Network and native seams are stubbed through provider overrides so the run
// needs no server; tokens, fonts, widgets and state switches are the real
// shipped code.
// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/horizon/application/horizon_auto_rules_controller.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/presentation/horizon_screen.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/calendar_connect_sheet.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/horizon_auto_block_panel.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

/// Renders the connect sheet on its real theme-aware sheet surface
/// (Warm Paper Light in light mode, Obsidian Dark in dark mode).
class _ConnectSheetSurface extends StatelessWidget {
  const _ConnectSheetSurface();

  @override
  Widget build(BuildContext context) => Material(
    color: calendarConnectSheetBackground(Theme.of(context).brightness),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
    ),
    child: const CalendarConnectSheet(),
  );
}

class _FixedHorizon extends HorizonController {
  _FixedHorizon(this.value);
  final HorizonState value;
  @override
  Future<HorizonState> build() async => value;
}

class _PendingHorizon extends HorizonController {
  @override
  Future<HorizonState> build() => Completer<HorizonState>().future;
}

class _FixedPrayer extends PrayerHorizon {
  _FixedPrayer(this.value);
  final PrayerHorizonState value;
  @override
  Future<PrayerHorizonState> build() async => value;
}

class _AutoBlockPanelSurface extends StatelessWidget {
  const _AutoBlockPanelSurface();

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Material(
      color: brightness == Brightness.dark
          ? LifeOSTokens.surfacesSurfaceDark
          : LifeOSTokens.surfacesSurfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(LifeOSTokens.radiusSheet),
        ),
      ),
      child: const HorizonAutoBlockPanel(),
    );
  }
}

class _FixedAutoRules extends HorizonAutoRulesController {
  _FixedAutoRules(this.value);
  final HorizonAutoRulesSnapshot value;
  @override
  Future<HorizonAutoRulesSnapshot> build() async => value;
}

class _PendingAutoRules extends HorizonAutoRulesController {
  @override
  Future<HorizonAutoRulesSnapshot> build() =>
      Completer<HorizonAutoRulesSnapshot>().future;
}

class _ErrorAutoRules extends HorizonAutoRulesController {
  @override
  Future<HorizonAutoRulesSnapshot> build() async =>
      throw StateError('auto-rules load failed');
}

const _savedAutoRules = HorizonAutoRulesSnapshot(
  rules: {
    'highlight_lock': HorizonAutoRule(
      ruleType: 'highlight_lock',
      enabled: true,
      bufferMinutes: 10,
    ),
    'prayer_buffer': HorizonAutoRule(
      ruleType: 'prayer_buffer',
      enabled: true,
      bufferMinutes: 15,
    ),
    'wind_down': HorizonAutoRule(ruleType: 'wind_down'),
  },
);

final _day = DateTime(2026, 12, 12, 14);

PrayerHorizonSnapshot _prayerSnapshot() =>
    const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: _day,
      utcOffsetSeconds: 2 * 3600,
    );

HorizonTimeline _timeline() {
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 12, 12, hour, minute);
  return HorizonTimeline(
    highlightTitle: 'Ship the Horizon timeline',
    googleConnected: true,
    events: [
      HorizonCalendarEvent(
        title: 'Coworker sync',
        start: at(9),
        end: at(9, 30),
        isOwned: false,
        providerEventId: 'coworker-meeting',
      ),
      HorizonCalendarEvent(
        title: 'LifeOS deep work block',
        start: at(11),
        end: at(12),
        isOwned: true,
        lifeosEventId: 'lifeos:11111111-1111-4111-8111-111111111111',
      ),
    ],
    busy: [HorizonBusyBlock(start: at(13), end: at(13, 30))],
    tasks: const [
      HorizonQueueTask(
        title: 'Ship invoice',
        status: 'open',
        pillarKey: 'career',
        workspaceTag: 'career_income',
      ),
      HorizonQueueTask(
        title: 'Design venture landing page',
        status: 'open',
        pillarKey: 'business',
        workspaceTag: 'business_mission',
      ),
      HorizonQueueTask(
        title: 'Quarterly report',
        status: 'done',
        pillarKey: 'career',
        workspaceTag: 'career_income',
      ),
    ],
  );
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
  final directory = Directory('${Directory.systemTemp.path}/task205b_shots')
    ..createSync(recursive: true);
  final bytes = data.buffer.asUint8List();
  final file = File('${directory.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK205B_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK205B_B64 $name ${offset ~/ chunk} '
      '${encoded.substring(offset, end)}',
    );
  }
  print('TASK205B_B64_END $name');
}

Widget _app({
  required Widget home,
  required List<Object> overrides,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  key: UniqueKey(),
  overrides: overrides.cast(),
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

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required Widget home,
  required List<Object> overrides,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  int frames = 12,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: home,
      overrides: overrides,
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester, frames);
  await _capture(name);
}

List<Object> _horizon(HorizonState state, {bool pending = false}) => [
  horizonControllerProvider.overrideWith(
    () => pending ? _PendingHorizon() : _FixedHorizon(state),
  ),
  prayerHorizonProvider.overrideWith(
    () => _FixedPrayer(PrayerHorizonPopulated(_prayerSnapshot())),
  ),
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('horizon tab: all five states + RTL + connect sheet', (
    tester,
  ) async {
    final populated = _horizon(HorizonPopulated(_timeline()));
    await _render(
      tester,
      name: 'horizon_tab-01-populated_dark_en',
      home: Scaffold(body: HorizonScreen(now: _day)),
      overrides: populated,
    );
    await _render(
      tester,
      name: 'horizon_tab-02-populated_light_en',
      home: Scaffold(body: HorizonScreen(now: _day)),
      overrides: populated,
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: 'horizon_tab-03-populated_dark_rtl_ar',
      home: Scaffold(body: HorizonScreen(now: _day)),
      overrides: populated,
      locale: const Locale('ar'),
    );
    await _render(
      tester,
      name: 'horizon_tab-04-empty_dark_en',
      home: Scaffold(body: HorizonScreen(now: _day)),
      overrides: _horizon(const HorizonEmpty()),
    );
    await _render(
      tester,
      name: 'horizon_tab-05-loading_dark_en',
      home: Scaffold(body: HorizonScreen(now: _day)),
      overrides: _horizon(const HorizonLoading(), pending: true),
    );
    await _render(
      tester,
      name: 'horizon_tab-06-offline_dark_en',
      home: Scaffold(body: HorizonScreen(now: _day)),
      overrides: _horizon(HorizonOffline(_timeline())),
    );
    await _render(
      tester,
      name: 'horizon_tab-07-error_dark_en',
      home: const Scaffold(body: HorizonScreen()),
      overrides: _horizon(const HorizonError()),
    );
    await _render(
      tester,
      name: 'horizon_tab-08-connect-sheet_dark_en',
      home: const Scaffold(
        body: SafeArea(
          child: Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: _ConnectSheetSurface(),
          ),
        ),
      ),
      overrides: _horizon(const HorizonEmpty()),
    );
    await _render(
      tester,
      name: 'horizon_tab-09-connect-sheet_light_en',
      home: const Scaffold(
        body: SafeArea(
          child: Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: _ConnectSheetSurface(),
          ),
        ),
      ),
      overrides: _horizon(const HorizonEmpty()),
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: 'horizon_tab-10-connect-sheet_dark_rtl_ar',
      home: const Scaffold(
        body: SafeArea(
          child: Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: _ConnectSheetSurface(),
          ),
        ),
      ),
      overrides: _horizon(const HorizonEmpty()),
      locale: const Locale('ar'),
    );
  });

  testWidgets('auto-block rules panel: entry, states and variants', (
    tester,
  ) async {
    List<Object> rules(HorizonAutoRulesController Function() create) => [
      ..._horizon(const HorizonEmpty()),
      horizonAutoRulesProvider.overrideWith(create),
    ];

    Widget panelHome() => const Scaffold(
      body: SafeArea(
        child: Align(
          alignment: AlignmentDirectional.bottomCenter,
          child: _AutoBlockPanelSurface(),
        ),
      ),
    );

    await _render(
      tester,
      name: 'horizon_auto_block-00-connect-sheet-entry_dark_en',
      home: const Scaffold(
        body: SafeArea(
          child: Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: _ConnectSheetSurface(),
          ),
        ),
      ),
      overrides: rules(() => _FixedAutoRules(_savedAutoRules)),
    );
    await tester.ensureVisible(find.text('Auto-Block Rules'));
    await tester.tap(find.text('Auto-Block Rules'));
    await _settle(tester, 14);
    expect(find.byType(HorizonAutoBlockPanel), findsOneWidget);
    await _capture('horizon_auto_block-01-panel-from-entry_dark_en');

    await _render(
      tester,
      name: 'horizon_auto_block-02-rules_light_en',
      home: panelHome(),
      overrides: rules(() => _FixedAutoRules(_savedAutoRules)),
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: 'horizon_auto_block-03-rules_dark_rtl_ar',
      home: panelHome(),
      overrides: rules(() => _FixedAutoRules(_savedAutoRules)),
      locale: const Locale('ar'),
    );
    await _render(
      tester,
      name: 'horizon_auto_block-04-loading_dark_en',
      home: panelHome(),
      overrides: rules(_PendingAutoRules.new),
      frames: 6,
    );
    await _render(
      tester,
      name: 'horizon_auto_block-05-unavailable_dark_en',
      home: panelHome(),
      overrides: rules(
        () => _FixedAutoRules(
          const HorizonAutoRulesSnapshot(unavailable: true),
        ),
      ),
    );
    await _render(
      tester,
      name: 'horizon_auto_block-06-error_dark_en',
      home: panelHome(),
      overrides: rules(_ErrorAutoRules.new),
    );
  });
}
