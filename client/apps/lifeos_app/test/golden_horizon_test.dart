@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/horizon/application/horizon_auto_rules_controller.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_timeline.dart';
import 'package:lifeos_app/features/horizon/presentation/horizon_screen.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/calendar_connect_sheet.dart';
import 'package:lifeos_app/features/horizon/presentation/widgets/horizon_auto_block_panel.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'golden_shared.dart';

class _FakeHorizonController extends HorizonController {
  _FakeHorizonController(this.value);

  final HorizonState value;

  @override
  Future<HorizonState> build() async => value;
}

class _PendingHorizonController extends HorizonController {
  @override
  Future<HorizonState> build() => Completer<HorizonState>().future;
}

class _FakeAutoRulesController extends HorizonAutoRulesController {
  _FakeAutoRulesController(this.value);

  final HorizonAutoRulesSnapshot value;

  @override
  Future<HorizonAutoRulesSnapshot> build() async => value;
}

class _PendingAutoRulesController extends HorizonAutoRulesController {
  @override
  Future<HorizonAutoRulesSnapshot> build() =>
      Completer<HorizonAutoRulesSnapshot>().future;
}

class _ErrorAutoRulesController extends HorizonAutoRulesController {
  @override
  Future<HorizonAutoRulesSnapshot> build() async =>
      throw StateError('load failed');
}

class _FakePrayerHorizon extends PrayerHorizon {
  _FakePrayerHorizon(this.value);

  final PrayerHorizonState value;

  @override
  Future<PrayerHorizonState> build() async => value;
}

PrayerHorizonSnapshot _prayerSnapshot(DateTime now) =>
    const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: now,
      // Fixed UTC+02:00 (Africa/Cairo): golden clock times must not depend on
      // the render machine's timezone (CI runners are UTC).
      utcOffsetSeconds: 2 * 3600,
    );

HorizonTimeline _timeline({bool fullQueues = false}) {
  final day = DateTime(2026, 12, 12);
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(day.year, day.month, day.day, hour, minute);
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
      if (fullQueues)
        HorizonCalendarEvent(
          title: 'Design review',
          start: at(15),
          end: at(16),
          isOwned: false,
          providerEventId: 'design-review',
        ),
    ],
    busy: [HorizonBusyBlock(start: at(13), end: at(13, 30))],
    tasks: [
      const HorizonQueueTask(
        title: 'Ship invoice',
        status: 'open',
        pillarKey: 'career',
        workspaceTag: 'career_income',
      ),
      const HorizonQueueTask(
        title: 'Design venture landing page',
        status: 'open',
        pillarKey: 'business',
        workspaceTag: 'business_mission',
      ),
      if (fullQueues) ...[
        const HorizonQueueTask(
          title: 'Quarterly report',
          status: 'done',
          pillarKey: 'career',
          workspaceTag: 'career_income',
        ),
        const HorizonQueueTask(
          title: 'Sketch pricing tiers',
          status: 'open',
          pillarKey: 'business',
          workspaceTag: 'business_mission',
        ),
      ],
    ],
  );
}

Widget _scene({
  required GoldenVariant variant,
  required HorizonState state,
  required DateTime now,
  bool pending = false,
  bool populatedPrayer = true,
}) {
  return goldenApp(
    variant: variant,
    overrides: [
      horizonControllerProvider.overrideWith(
        () => pending
            ? _PendingHorizonController()
            : _FakeHorizonController(state),
      ),
      prayerHorizonProvider.overrideWith(
        () => _FakePrayerHorizon(
          populatedPrayer
              ? PrayerHorizonPopulated(_prayerSnapshot(now))
              : const PrayerHorizonEmpty(),
        ),
      ),
    ],
    home: Scaffold(body: HorizonScreen(now: now)),
  );
}

Widget _connectSheetScene({
  required GoldenVariant variant,
  required HorizonState state,
  required DateTime now,
}) {
  final themed = goldenApp(
    variant: variant,
    overrides: [
      horizonControllerProvider.overrideWith(
        () => _FakeHorizonController(state),
      ),
    ],
    home: Builder(
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: Material(
              color: calendarConnectSheetBackground(
                Theme.of(context).brightness,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(LifeOSTokens.radiusSheet),
                ),
              ),
              child: const CalendarConnectSheet(),
            ),
          ),
        ),
      ),
    ),
  );
  return themed;
}

Widget _autoBlockPanelScene({
  required GoldenVariant variant,
  required HorizonAutoRulesController Function() createController,
}) {
  return goldenApp(
    variant: variant,
    overrides: [horizonAutoRulesProvider.overrideWith(createController)],
    home: Builder(
      builder: (context) {
        final brightness = Theme.of(context).brightness;
        return Scaffold(
          body: SafeArea(
            child: Align(
              alignment: AlignmentDirectional.bottomCenter,
              child: Material(
                color: brightness == Brightness.dark
                    ? LifeOSTokens.surfacesSurfaceDark
                    : LifeOSTokens.surfacesSurfaceLight,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(LifeOSTokens.radiusSheet),
                  ),
                ),
                child: const HorizonAutoBlockPanel(),
              ),
            ),
          ),
        );
      },
    ),
  );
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

void main() {
  setUpAll(loadAppFonts);

  final day = DateTime(2026, 12, 12, 14);

  final scenes = <String, Widget Function(GoldenVariant)>{
    'horizon_tab_populated': (variant) => _scene(
      variant: variant,
      state: HorizonPopulated(_timeline()),
      now: day,
    ),
    'horizon_tab_populated_work_private': (variant) => _scene(
      variant: variant,
      state: HorizonPopulated(_timeline(fullQueues: true)),
      now: day,
    ),
    'horizon_tab_empty': (variant) => _scene(
      variant: variant,
      state: const HorizonEmpty(),
      now: day,
      populatedPrayer: false,
    ),
    'horizon_tab_loading': (variant) => _scene(
      variant: variant,
      state: const HorizonLoading(),
      now: day,
      pending: true,
      populatedPrayer: false,
    ),
    'horizon_tab_offline': (variant) => _scene(
      variant: variant,
      state: HorizonOffline(_timeline()),
      now: day,
    ),
    'horizon_tab_error': (variant) => _scene(
      variant: variant,
      state: const HorizonError(),
      now: day,
      populatedPrayer: false,
    ),
    'horizon_tab_connect_sheet': (variant) => _connectSheetScene(
      variant: variant,
      state: const HorizonEmpty(),
      now: day,
    ),
    'horizon_auto_block_panel_rules': (variant) => _autoBlockPanelScene(
      variant: variant,
      createController: () => _FakeAutoRulesController(_savedAutoRules),
    ),
    'horizon_auto_block_panel_loading': (variant) => _autoBlockPanelScene(
      variant: variant,
      createController: _PendingAutoRulesController.new,
    ),
    'horizon_auto_block_panel_error': (variant) => _autoBlockPanelScene(
      variant: variant,
      createController: _ErrorAutoRulesController.new,
    ),
    'horizon_auto_block_panel_unavailable': (variant) => _autoBlockPanelScene(
      variant: variant,
      createController: () => _FakeAutoRulesController(
        const HorizonAutoRulesSnapshot(unavailable: true),
      ),
    ),
  };

  for (final scene in scenes.entries) {
    for (final variant in goldenVariants) {
      testWidgets('golden ${scene.key}_${variant.name}', (tester) async {
        applyVariant(tester, variant);
        await tester.pumpWidget(scene.value(variant));
        await tester.pump(const Duration(milliseconds: 350));
        // The loading shimmer repeats forever, so it can never "settle".
        if (!scene.key.contains('loading')) {
          await tester.pumpAndSettle();
        }
        final finder = switch (scene.key) {
          'horizon_tab_connect_sheet' => find.byType(CalendarConnectSheet),
          final key when key.startsWith('horizon_auto_block_panel_') =>
            find.byType(HorizonAutoBlockPanel),
          _ => find.byType(HorizonScreen),
        };
        await expectLater(
          finder,
          matchesGoldenFile('goldens/${scene.key}_${variant.name}.png'),
        );
      });
    }
  }
}
