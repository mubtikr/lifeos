// Device walkthrough for TASK-303B: the Health & Habits Deep View rendered
// from the app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2), in Dark EN, Light EN and Dark RTL AR — including scrolled
// captures of every section and the Offline face — plus a real network
// round-trip of the Dio-backed HealthHabitsGateway against a loopback HTTP
// server capturing actual requests/responses (Doc 09 v3.5).
//
// The repository/platform capabilities are stubbed through provider overrides
// so the screenshot run needs no backend; tokens, fonts, widgets and state
// switches are the real shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/health_habits/application/health_habits_controller.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/domain/condition_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/health_decimal.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/domain/trend_models.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

class _FixedController extends HealthHabitsController {
  _FixedController(this.value);

  final HealthHabitsState value;

  @override
  Future<HealthHabitsState> build() async => value;
}

HabitCard _habit({
  String id = 'habit-1',
  String title = 'Read 1 page',
  HabitStage stage = HabitStage.seed,
  String momentum = '81.73',
  int misses = 0,
  UnlockCriteriaView? unlock,
}) => HabitCard(
  id: id,
  title: title,
  pillarId: 'pillar-health',
  stage: stage,
  momentumScore: ExactDecimal.parse(momentum),
  progression: ProgressionView(
    consecutiveMisses: misses,
    consistency14dPct: ExactDecimal.parse('85.71'),
    continuousTargetDays: 0,
    nextStage: HabitStage.sprout,
    sproutVolumeIncreaseMinPct: 25,
    sproutVolumeIncreaseMaxPct: 50,
  ),
  anchorEvent: 'Fajr',
  seedAction: 'read 1 physical page',
  targetAction: 'read 20 pages',
  unlockExplanation: unlock,
  primaryCategoryId: null,
);

List<HabitCard> _habits() => [
  _habit(),
  _habit(
    id: 'habit-2',
    title: 'Push-ups',
    stage: HabitStage.sprout,
    momentum: '88.00',
    misses: 2,
  ),
  _habit(
    id: 'habit-inc',
    title: 'Meditate 1 minute',
    stage: HabitStage.incubator,
    momentum: '0.00',
    unlock: const UnlockCriteriaView(
      activeBuilding: 2,
      criteria: 'Unlock when both habits pass 80% stability',
      stabilityThresholdPct: 80,
    ),
  ),
];

const _conditions = [
  ConditionCard(
    id: 'cond-1',
    conditionName: 'Patellofemoral knee syndrome',
    category: 'chronic',
    severity: 'recovering',
    safetyConstraints: ['no_high_impact_running'],
    active: true,
  ),
];

const _rules = [
  ContraindicationCard(
    key: 'no_high_impact_running',
    conditionId: 'cond-1',
    conditionName: 'Patellofemoral knee syndrome',
    severity: 'recovering',
  ),
];

HealthTrends _trends() => HealthTrends(
  sleepHours: TrendSeries(
    points: [
      for (var day = 0; day < 7; day++)
        TrendPoint(
          at: DateTime.utc(2026, 12, day + 1, 12),
          value: 6.5 + day * 0.1,
        ),
    ],
  ),
  hrvMs: TrendSeries(
    points: [
      for (var day = 0; day < 7; day++)
        TrendPoint(
          at: DateTime.utc(2026, 12, day + 1, 8),
          value: 45 + day.toDouble(),
        ),
    ],
  ),
  observedSource: 'apple_healthkit',
);

HealthHabitsPopulated _populated({ReadinessState? readiness}) =>
    HealthHabitsPopulated(
      habits: _habits(),
      conditions: _conditions,
      contraindications: _rules,
      readiness:
          readiness ??
          const ManualReadiness(subjective: 4, manualSleepHours: 7.5),
      trends: _trends(),
      usesHealthKit: true,
      wearablePermissionGranted: true,
    );

HealthHabitsOffline _offline() => const HealthHabitsOffline(
  habits: [],
  conditions: _conditions,
  contraindications: _rules,
  readiness: ManualReadiness(subjective: 4, manualSleepHours: 7.5),
  trends: null,
  usesHealthKit: false,
  wearablePermissionGranted: null,
);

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

Future<void> _settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _capture(String name) async {
  final boundary =
      _rootKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 1.5);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  print(
    'TASK303B_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required HealthHabitsState state,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  String? scrollTarget,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: const HealthDeepViewScreen(),
      overrides: [
        healthHabitsControllerProvider.overrideWith(
          () => _FixedController(state),
        ),
      ],
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  if (scrollTarget != null) {
    await tester.scrollUntilVisible(
      find.text(scrollTarget),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(tester, 6);
  }
  await _capture(name);
}

Map<String, Object?> _habitWire() => {
  'id': 'habit-1',
  'pillar_id': 'pillar-health',
  'title': 'Read 1 page',
  'anchor_event': 'Fajr',
  'seed_action': 'read 1 physical page',
  'target_action': 'read 20 pages',
  'stage': 'seed',
  'momentum_score': '81.73',
  'progression': {
    'consecutive_misses': 0,
    'consistency_14d_pct': '85.71',
    'continuous_target_days': 0,
    'next_stage': 'sprout',
    'sprout_volume_increase_min_pct': 25,
    'sprout_volume_increase_max_pct': 50,
  },
  'unlock_explanation': null,
};

Map<String, Object?> _conditionWire() => {
  'id': 'cond-1',
  'condition_name': 'Patellofemoral knee syndrome',
  'category': 'chronic',
  'severity': 'recovering',
  'safety_constraints': ['no_high_impact_running'],
  'active': true,
};

Map<String, Object?> _ruleWire() => {
  'key': 'no_high_impact_running',
  'condition_id': 'cond-1',
  'condition_name': 'Patellofemoral knee syndrome',
  'severity': 'recovering',
};

Future<void> _runGatewayNetworkCapture() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final records = <Map<String, Object?>>[];
  final subscription = server.listen((request) async {
    final bodyText = await utf8.decoder.bind(request).join();
    final path = request.uri.path;
    final method = request.method;
    String responseBody;
    int status;
    if (method == 'GET' && path == '/api/v1/habits') {
      status = 200;
      responseBody = jsonEncode([_habitWire()]);
    } else if (method == 'POST' && path == '/api/v1/habits') {
      status = 200;
      responseBody = jsonEncode(_habitWire());
    } else if (method == 'POST' && path.endsWith('/logs')) {
      status = 200;
      responseBody = jsonEncode(_habitWire());
    } else if (method == 'POST' && path.endsWith('/activate')) {
      status = 200;
      responseBody = jsonEncode({
        ..._habitWire(),
        'stage': 'incubator',
        'unlock_explanation': {
          'active_building': 2,
          'criteria': 'Unlock when both habits pass 80% stability',
          'stability_threshold_pct': 80,
        },
      });
    } else if (method == 'GET' && path == '/api/v1/health/conditions') {
      status = 200;
      responseBody = jsonEncode([_conditionWire()]);
    } else if (method == 'POST' && path == '/api/v1/health/conditions') {
      status = 201;
      responseBody = jsonEncode(_conditionWire());
    } else if (method == 'PATCH' &&
        path.startsWith('/api/v1/health/conditions/')) {
      status = 200;
      responseBody = jsonEncode({..._conditionWire(), 'active': false});
    } else if (method == 'DELETE' &&
        path.startsWith('/api/v1/health/conditions/')) {
      status = 204;
      responseBody = '';
    } else if (method == 'GET' &&
        path == '/api/v1/health/conditions/contraindications') {
      status = 200;
      responseBody = jsonEncode([_ruleWire()]);
    } else if (method == 'GET' && path == '/api/v1/identity/pillars') {
      status = 200;
      responseBody = jsonEncode([
        {
          'id': 'pillar-health',
          'pillar_key': 'health',
          'weekly_floor_hours': '3.00',
        },
      ]);
    } else {
      status = 404;
      responseBody = jsonEncode({'error': 'not found'});
    }
    request.response.statusCode = status;
    if (responseBody.isNotEmpty) {
      request.response.headers.contentType = ContentType.json;
      request.response.write(responseBody);
    }
    await request.response.close();
    records.add({
      'method': method,
      'path':
          request.uri.path +
          (request.uri.query.isEmpty ? '' : '?${request.uri.query}'),
      'requestContentType': request.headers.contentType?.mimeType,
      'requestBody': bodyText.isEmpty ? null : bodyText,
      'status': status,
      'responseBody': responseBody,
    });
  });
  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
  final gateway = DioHealthHabitsGateway(dio);
  await gateway.listHabits(asOf: '2026-12-16');
  await gateway.createHabit(
    title: 'Read 1 page',
    pillarId: 'pillar-health',
    anchorEvent: 'Fajr',
    seedAction: 'read 1 physical page',
    targetAction: 'read 20 pages',
  );
  await gateway.logHabit(
    habitId: 'habit-1',
    date: '2026-12-16',
    status: 'done',
    clientEventId: 'hci-demo-event',
    asOf: '2026-12-16',
  );
  await gateway.activateHabit('habit-inc', asOf: '2026-12-16');
  await gateway.listConditions();
  await gateway.createCondition(
    conditionName: 'Patellofemoral knee syndrome',
    category: 'chronic',
    severity: 'recovering',
    safetyConstraints: const ['no_high_impact_running'],
  );
  await gateway.updateCondition('cond-1', active: false);
  await gateway.deleteCondition('cond-1');
  await gateway.contraindications();
  await gateway.listPillars();
  await subscription.cancel();
  await server.close(force: true);
  print('TASK303B_NETWORK ${jsonEncode(records)}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TASK-303B deep view: three variants + states + scrolled sections '
    '(device pixels)',
    (tester) async {
      await _render(tester, name: '01-populated_dark_en', state: _populated());
      await _render(
        tester,
        name: '02-populated_light_en',
        state: _populated(),
        brightness: Brightness.light,
      );
      await _render(
        tester,
        name: '03-populated_dark_rtl_ar',
        state: _populated(),
        locale: const Locale('ar'),
      );
      await _render(
        tester,
        name: '04-loading_dark_en',
        state: const HealthHabitsLoading(),
      );
      await _render(
        tester,
        name: '05-empty_dark_en',
        state: const HealthHabitsEmpty(),
      );
      await _render(
        tester,
        name: '06-error_dark_en',
        state: const HealthHabitsError(),
      );
      await _render(
        tester,
        name: '07-calibrating_dark_en',
        state: _populated(readiness: const CalibratingReadiness(day: 3)),
      );
      await _render(
        tester,
        name: '08-habits-incubator_dark_en',
        state: _populated(),
        scrollTarget: 'Habit incubator',
      );
      await _render(
        tester,
        name: '09-conditions-wearable_dark_en',
        state: _populated(),
        scrollTarget: 'Connected wearable & DIY webhook',
      );
      await _render(
        tester,
        name: '10-offline_dark_en',
        state: _offline(),
      );
      await _render(
        tester,
        name: '11-conditions-wearable_dark_rtl_ar',
        state: _populated(),
        locale: const Locale('ar'),
        scrollTarget: 'الحالات الطبية وقيود السلامة',
      );
      await _render(
        tester,
        name: '12-habits-incubator_dark_rtl_ar',
        state: _populated(),
        locale: const Locale('ar'),
        scrollTarget: 'حاضنة العادات',
      );
    },
  );

  testWidgets('TASK-303B gateway network round-trip (loopback HTTP)', (
    tester,
  ) async {
    await _runGatewayNetworkCapture();
  });
}
