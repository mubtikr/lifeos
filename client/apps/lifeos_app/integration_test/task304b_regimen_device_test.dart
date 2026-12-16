// Device walkthrough for TASK-304B: the Regimen & Labs sub-tab, Today Home
// Card 4 regimen slots, the Temporal Horizon fasted buffer pill, the sheets,
// and a real loopback HTTP round-trip through DioRegimenGateway — rendered
// from the app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2, Addenda v3.5/v3.6).
//
// Auth/back-end are stubbed through provider overrides (or a loopback server)
// so the run needs no external server; everything visual is the real app:
// real tokens, real fonts, real widgets.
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
import 'package:lifeos_app/features/health_habits/application/lab_trends_controller.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_buffer_activity_host.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_gateway.dart';
import 'package:lifeos_app/features/health_habits/data/regimen_repository.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_buffer.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/add_edit_regimen_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/add_lab_result_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/doctor_summary_sheet.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_section_switch.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:lifeos_app/features/spiritual/data/offline_prayer_times_source.dart';
import 'package:lifeos_app/features/spiritual/presentation/widgets/temporal_horizon_card.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../test/health_habits/task303b_support.dart';
import '../test/health_habits/task304b_support.dart';
import '../test/task103b_support.dart';

GlobalKey _rootKey = GlobalKey();

class _FixedHealthController extends HealthHabitsController {
  _FixedHealthController(this.value);

  final HealthHabitsState value;

  @override
  Future<HealthHabitsState> build() async => value;
}

class _FixedRegimenController extends RegimenStackController {
  _FixedRegimenController(this.value);

  final RegimenStackState value;

  @override
  Future<RegimenStackState> build() async => value;
}

class _FixedSummaryController extends LabSummaryController {
  _FixedSummaryController(this.value);

  final LabSummaryState value;

  @override
  Future<LabSummaryState> build() async => value;
}

class _StaticHorizon extends PrayerHorizon {
  @override
  Future<PrayerHorizonState> build() async => PrayerHorizonPopulated(
    const OfflinePrayerTimesSource().build(
      city: cityById('cairo')!,
      now: DateTime(2026, 12, 16, 7, 10),
      utcOffsetSeconds: 2 * 3600,
    ),
  );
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

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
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
    'TASK304B_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
}

Future<void> _scrollTo(WidgetTester tester, String target) async {
  await tester.scrollUntilVisible(
    find.text(target),
    260,
    scrollable: find.byType(Scrollable).first,
  );
  await _settle(tester, 6);
}

Future<void> _renderRegimenTab(
  WidgetTester tester, {
  required String name,
  required RegimenStackState state,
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
          () => _FixedHealthController(samplePopulatedState()),
        ),
        regimenStackControllerProvider.overrideWith(
          () => _FixedRegimenController(state),
        ),
      ],
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  tester
      .widget<HealthSectionSwitch>(find.byType(HealthSectionSwitch))
      .onChanged(HealthDeepViewSection.regimenLabs);
  await _settle(tester, 8);
  if (scrollTarget != null) {
    await _scrollTo(tester, scrollTarget);
  }
  await _capture(name);
}

Future<void> _renderHorizonBuffer(WidgetTester tester) async {
  _rootKey = GlobalKey();
  final now = DateTime(2026, 12, 16, 7, 10);
  await tester.pumpWidget(
    _app(
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
            child: TemporalHorizonCard(now: now, live: false),
          ),
        ),
      ),
      overrides: [
        prayerHorizonProvider.overrideWith(_StaticHorizon.new),
        regimenStackControllerProvider.overrideWith(
          () => _FixedRegimenController(sampleBufferState()),
        ),
      ],
    ),
  );
  await _settle(tester, 8);
  await _capture('10-horizon-buffer_dark_en');
}

Future<void> _renderTodayCard4(WidgetTester tester) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: Scaffold(body: TodayScreen(now: fixtureNow)),
      overrides: [
        todayHomeProvider.overrideWith(
          () => FakeTodayHome(samplePopulatedDay()),
        ),
        prayerHorizonProvider.overrideWith(FixedHorizon.new),
        regimenStackControllerProvider.overrideWith(
          () => _FixedRegimenController(sampleRegimenState()),
        ),
      ],
    ),
  );
  await _settle(tester, 12);
  await _capture('11-today-card4_dark_en');
}

Future<void> _renderSheets(WidgetTester tester) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: const Scaffold(
        body: SingleChildScrollView(child: RegimenEditorSheet()),
      ),
      overrides: const [],
    ),
  );
  await _settle(tester, 6);
  await tester.ensureVisible(find.byType(LifeOsButton).last);
  await tester.pump();
  await tester.tap(find.byType(LifeOsButton).last);
  await _settle(tester, 6);
  await _capture('12-add-sheet-validation_dark_en');

  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: const Scaffold(
        body: SingleChildScrollView(child: AddLabResultSheet()),
      ),
      overrides: const [],
    ),
  );
  await _settle(tester, 6);
  await _capture('13-lab-sheet_dark_en');

  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: const Scaffold(
        body: SingleChildScrollView(child: DoctorSummarySheet()),
      ),
      overrides: [
        labSummaryControllerProvider.overrideWith(
          () => _FixedSummaryController(LabSummaryLoaded(sampleSummary())),
        ),
      ],
    ),
  );
  await _settle(tester, 6);
  await _capture('14-summary-sheet_dark_en');
}

Map<String, Object?> _slotWire({
  String group = 'morning_fasted',
  String name = 'Levothyroxine',
  String regimenId = 'reg-levo',
  String regimenType = 'prescription_critical',
  String status = 'pending',
}) => {
  'active_ingredients': ['levothyroxine'],
  'fasted_buffer_min': 45,
  'food_rule': 'empty_stomach',
  'group': group,
  'name': name,
  'pills_remaining': 8,
  'regimen_id': regimenId,
  'regimen_type': regimenType,
  'scheduled_for': '2026-12-16T07:00:00.000Z',
  'shifted_by_conflict': false,
  'status': status,
  'timing_anchor': 'upon_waking_fasted',
};

Map<String, Object?> _regimenWire({
  String id = 'reg-levo',
  String name = 'Levothyroxine',
  int pills = 8,
}) => {
  'id': id,
  'name': name,
  'regimen_type': 'prescription_critical',
  'active': true,
  'active_ingredients': ['levothyroxine'],
  'brand_consistency_required': true,
  'dosage_amount': '50',
  'dosage_unit': 'mcg',
  'estimated_pack_cost_egp': '265.0000',
  'fasted_buffer_min': 45,
  'food_rule': 'empty_stomach',
  'pack_size': 30,
  'pills_remaining': pills,
  'refill_threshold_days': 7,
  'timing_anchor': 'upon_waking_fasted',
};

Map<String, Object?> _conflictWire() => {
  'code': 'ABSORPTION_CONFLICT',
  'conflicting_regimen_id': 'reg-multi',
  'conflicting_regimen_name': 'Limitless Man',
  'conflicting_ingredients': ['calcium', 'iron', 'magnesium', 'zinc'],
  'disclaimer': 'Educational safety check',
  'fasted_regimen_id': 'reg-levo',
  'fasted_regimen_name': 'Levothyroxine',
  'message': 'Separate by at least 4h',
  'required_gap_minutes': 240,
  'safe_from': '2026-12-16T11:00:00.000Z',
};

Map<String, Object?> _proposalWire() => {
  'name': 'Limitless Man',
  'proposed_anchor': 'with_main_meal',
  'rationale': 'Safe after 4h with the main meal',
  'regimen_id': 'reg-multi',
  'proposed_time': '2026-12-16T11:00:00.000Z',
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
    if (method == 'GET' && path == '/api/v1/health/regimens/stack') {
      status = 200;
      responseBody = jsonEncode({
        'date': '2026-12-16',
        'disclaimer': 'Educational safety check',
        'slots': [
          _slotWire(),
          _slotWire(
            group: 'with_lunch',
            name: 'Limitless Man',
            regimenId: 'reg-multi',
            regimenType: 'daily_supplement',
          ),
        ],
        'conflicts': [_conflictWire()],
        'proposals': [_proposalWire()],
        'ripple_shifts': <Object?>[],
      });
    } else if (method == 'GET' && path == '/api/v1/health/regimens/logs') {
      status = 200;
      responseBody = jsonEncode(<Object?>[]);
    } else if (method == 'GET' && path == '/api/v1/health/regimens') {
      status = 200;
      responseBody = jsonEncode([
        _regimenWire(),
        _regimenWire(id: 'reg-multi', name: 'Limitless Man'),
      ]);
    } else if (method == 'POST' && path.endsWith('/logs')) {
      status = 200;
      responseBody = jsonEncode({
        'disclaimer': 'Educational safety check',
        'log': {
          'id': 'log-1',
          'regimen_id': 'reg-levo',
          'client_event_id': 'rde-demo',
          'scheduled_for': '2026-12-16T07:00:00.000Z',
          'taken_at': '2026-12-16T07:00:00.000Z',
          'status': 'taken',
          'shifted_by_conflict': false,
        },
        'persisted': true,
        'pills_remaining': 7,
        'refill_due': true,
        'refill_threshold_days': 7,
        'safe_coffee_meal_at': '2026-12-16T07:45:00.000Z',
        'ripple_shifts': <Object?>[],
      });
    } else if (method == 'PATCH' &&
        path.startsWith('/api/v1/health/regimens/')) {
      status = 200;
      responseBody = jsonEncode({
        'disclaimer': 'Educational safety check',
        'regimen': _regimenWire(
          id: 'reg-multi',
          name: 'Limitless Man',
        ),
        'warnings': <Object?>[],
        'proposals': <Object?>[],
      });
    } else if (method == 'POST' && path.endsWith('/restock')) {
      status = 200;
      responseBody = jsonEncode(_regimenWire(pills: 38));
    } else if (method == 'GET' && path == '/api/v1/health/labs/results') {
      status = 200;
      responseBody = jsonEncode({
        'results': [
          {
            'id': 'lab-1',
            'biomarker_key': 'tsh',
            'panel_name': 'Thyroid Panel',
            'value': '3.2000',
            'unit': 'mIU/L',
            'ref_low': '0.4000',
            'ref_high': '4.0000',
            'tested_at': '2026-12-01T09:00:00.000Z',
            'next_due_date': '2027-01-15',
          },
        ],
      });
    } else if (method == 'GET' && path == '/api/v1/health/labs/summary') {
      status = 200;
      responseBody = jsonEncode({
        'markdown': '| Biomarker | Value |\n| TSH | 3.2 |',
        'disclaimer': 'Educational only',
      });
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
      'requestBody': bodyText.isEmpty ? null : bodyText,
      'status': status,
    });
  });

  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
  final gateway = DioRegimenGateway(dio);
  final repository = CachedRegimenRepository(
    gateway: gateway,
    cache: MemoryHealthCache(),
  );
  final snapshot = await repository.loadStack(date: '2026-12-16');
  final outcomes = await repository.takeAllInSlot(
    SlotGroupView(
      key: SlotGroupKey.morningFasted,
      slots: [snapshot.stack.slots.first],
    ),
    takenAt: DateTime.utc(2026, 12, 16, 7),
  );
  await repository.autoSpaceSafely(snapshot.stack.proposals);
  await repository.restock(regimenId: 'reg-levo', pillsAdded: 30);
  final labs = await repository.loadLabs();
  final summary = await repository.loadSummary();
  await subscription.cancel();
  await server.close(force: true);

  expect(outcomes.single.safeCoffeeMealAt, isNotNull);
  expect(outcomes.single.refillDue, isTrue);
  expect(labs.results.single.value!.formatTrimmed(), '3.2');
  expect(summary.markdown, contains('TSH'));
  print('TASK304B_NETWORK ${jsonEncode(records)}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TASK-304B regimen flows: variants, states, sheets (device)', (
    tester,
  ) async {
    final clean = sampleRegimenState(
      stack: sampleDayStack(withConflict: false, withProposals: false),
      labs: sampleLabs(withBreach: false),
    );
    final conflict = sampleRegimenState();
    final offline = RegimenStackOffline(
      stack: conflict.stack,
      regimens: conflict.regimens,
      labs: conflict.labs,
      buffer: conflict.buffer,
      refillDueIds: conflict.refillDueIds,
      labsFailed: false,
    );
    await _renderRegimenTab(
      tester,
      name: '01-tab-populated_dark_en',
      state: clean,
    );
    await _renderRegimenTab(
      tester,
      name: '02-tab-conflict_dark_en',
      state: conflict,
      scrollTarget: 'Spacing conflict alerts',
    );
    await _renderRegimenTab(
      tester,
      name: '03-tab-labs_dark_en',
      state: conflict,
      scrollTarget: 'Lab panels & Doctor Summary',
    );
    await _renderRegimenTab(
      tester,
      name: '04-tab-populated_light_en',
      state: clean,
      brightness: Brightness.light,
    );
    await _renderRegimenTab(
      tester,
      name: '05-tab-populated_dark_rtl_ar',
      state: conflict,
      locale: const Locale('ar'),
      scrollTarget: 'تنبيهات تعارض التباعد',
    );
    await _renderRegimenTab(
      tester,
      name: '06-tab-empty_dark_en',
      state: const RegimenStackEmpty(),
    );
    await _renderRegimenTab(
      tester,
      name: '07-tab-loading_dark_en',
      state: const RegimenStackLoading(),
    );
    await _renderRegimenTab(
      tester,
      name: '08-tab-offline_dark_en',
      state: offline,
    );
    await _renderRegimenTab(
      tester,
      name: '09-tab-error_dark_en',
      state: const RegimenStackError(),
    );
    await _renderHorizonBuffer(tester);
    await _renderTodayCard4(tester);
    await _renderSheets(tester);
  });

  testWidgets('TASK-304B regimen/labs gateway round-trip (loopback HTTP)', (
    tester,
  ) async {
    await _runGatewayNetworkCapture();
  });

  testWidgets('TASK-304B Live Activity host degrades safely (platform)', (
    tester,
  ) async {
    // Render the horizon + buffer pill so a host-side simulator screenshot
    // shows the in-app pill alongside the system Live Activity (Doc 09 v3.5).
    _rootKey = GlobalKey();
    final now = DateTime.now();
    await tester.pumpWidget(
      _app(
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
              child: TemporalHorizonCard(now: now, live: false),
            ),
          ),
        ),
        overrides: [
          prayerHorizonProvider.overrideWith(_StaticHorizon.new),
          regimenStackControllerProvider.overrideWith(
            () => _FixedRegimenController(
              sampleRegimenState(
                stack: sampleDayStack(withTakenFasted: true),
                buffer: RegimenBufferView(
                  regimenId: 'reg-levo',
                  regimenName: 'Levothyroxine',
                  takenAt: now,
                  safeAt: now.add(const Duration(minutes: 45)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    await _settle(tester, 8);
    const host = PigeonRegimenBufferActivityHost();
    final safeAt = now.add(const Duration(minutes: 45));
    await host.startRegimenBuffer(regimenName: 'Levothyroxine', safeAt: safeAt);
    if (Platform.isIOS) {
      // Hold the activity for a host-side simulator screenshot — Doc 09 v3.5
      // real device evidence.
      print('TASK304B_LIVE_ACTIVITY_STARTED');
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      print('TASK304B_LIVE_ACTIVITY_HELD');
    }
    await host.endRegimenBuffer();
    print('TASK304B_ACTIVITY_HOST ok');
  });
}
