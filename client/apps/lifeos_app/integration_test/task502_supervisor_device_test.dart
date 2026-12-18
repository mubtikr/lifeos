// Device walkthrough for TASK-502: AI Calendar Supervisor Proposal &
// Rebalance UI — rendered from the app's own pixels on Android (Genymotion),
// iOS Simulator and macOS (Doc 09 Guard 2), in Dark EN, Light EN and Dark
// RTL AR, across all five states, the Today Home triage banner (≤4-card cap),
// the interactive Future Self coach card and the macOS War Room inspector
// queue — plus a real loopback network round-trip of the Dio-backed
// SupervisorGateway capturing actual requests/responses (Doc 09 v3.5).
//
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/presentation/widgets/coach_cards/supervisor_proposal_card.dart';
import 'package:lifeos_app/features/health_habits/application/regimen_stack_controller.dart';
import 'package:lifeos_app/features/spiritual/application/prayer_horizon_controller.dart';
import 'package:lifeos_app/features/today/application/supervisor_proposals_controller.dart';
import 'package:lifeos_app/features/today/application/today_controller.dart';
import 'package:lifeos_app/features/today/data/scoped_cache_store.dart';
import 'package:lifeos_app/features/today/data/supervisor_gateway.dart';
import 'package:lifeos_app/features/today/presentation/today_screen.dart';
import 'package:lifeos_app/features/today/presentation/widgets/hero_highlight_card.dart';
import 'package:lifeos_app/features/today/presentation/widgets/pending_triage_banner.dart';
import 'package:lifeos_app/features/today/presentation/widgets/supervisor_triage_sheet.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/presentation/war_room_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../test/health_habits/task304b_support.dart';
import '../test/supervisor_support.dart';
import '../test/task103b_support.dart';
import '../test/war_room_support.dart';

GlobalKey _rootKey = GlobalKey();

Future<void> _settle(WidgetTester tester, [int frames = 14]) async {
  for (var i = 0; i < frames; i += 1) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> _capture(String name) async {
  final object = _rootKey.currentContext?.findRenderObject();
  if (object is! RenderRepaintBoundary) return;
  final image = await object.toImage(pixelRatio: 1.5);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return;
  final bytes = data.buffer.asUint8List();
  final dir = Directory('${Directory.systemTemp.path}/task502_shots')
    ..createSync(recursive: true);
  final file = File('${dir.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK502_SHOT ${file.path}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK502_B64 $name ${offset ~/ chunk} ${encoded.substring(offset, end)}',
    );
  }
  print('TASK502_B64_END $name');
}

Widget _app({
  required Widget home,
  List<Object> overrides = const [],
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

Widget _sheetHome() => const Scaffold(
  body: Align(
    alignment: AlignmentDirectional.bottomCenter,
    child: SupervisorTriageSheet(),
  ),
);

SupervisorProposalsState _populatedWithPlan() => samplePopulated(
  proposals: [
    sampleSecondProposal(),
    sampleProposal(
      id: 'rebalance-proposal-1',
      start: DateTime(2026, 12, 18, 16, 15),
      end: DateTime(2026, 12, 18, 17, 15),
    ),
  ],
  rebalancePlan: sampleRebalancePlan(),
);

Future<void> _render(
  WidgetTester tester,
  String name, {
  required Widget home,
  List<Object> overrides = const [],
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  Size surface = const Size(390, 844),
  bool settle = true,
}) async {
  tester.view
    ..physicalSize = surface
    ..devicePixelRatio = 1;
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: home,
      overrides: overrides,
      brightness: brightness,
      locale: locale,
    ),
  );
  if (settle) {
    await _settle(tester);
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }
  expect(tester.takeException(), isNull, reason: name);
  await _capture(name);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Supervisor sheet renders all five states and 3 variants', (
    tester,
  ) async {
    List<Override> overrides(SupervisorProposalsState state) => [
      supervisorProposalsProvider.overrideWith(
        () => FixedSupervisorProposals(state),
      ),
    ];

    await _render(
      tester,
      'sheet_populated_dark_en',
      home: _sheetHome(),
      overrides: overrides(samplePopulated()),
    );
    await _render(
      tester,
      'sheet_populated_light_en',
      home: _sheetHome(),
      overrides: overrides(samplePopulated()),
      brightness: Brightness.light,
    );
    await _render(
      tester,
      'sheet_populated_dark_rtl_ar',
      home: _sheetHome(),
      overrides: overrides(samplePopulated()),
      locale: const Locale('ar'),
    );
    await _render(
      tester,
      'sheet_rebalance_dark_en',
      home: _sheetHome(),
      overrides: overrides(_populatedWithPlan()),
    );
    await _render(
      tester,
      'sheet_empty_dark_en',
      home: _sheetHome(),
      overrides: overrides(const SupervisorProposalsEmpty()),
    );
    await _render(
      tester,
      'sheet_loading_dark_en',
      home: _sheetHome(),
      overrides: [
        supervisorProposalsProvider.overrideWith(
          PendingSupervisorProposals.new,
        ),
      ],
      settle: false,
    );
    await _render(
      tester,
      'sheet_offline_dark_en',
      home: _sheetHome(),
      overrides: overrides(samplePopulated(offline: true)),
    );
    await _render(
      tester,
      'sheet_error_dark_en',
      home: _sheetHome(),
      overrides: overrides(const SupervisorProposalsError()),
    );
  });

  testWidgets('Today Home keeps the 4-card cap and opens the sheet', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 1100)
      ..devicePixelRatio = 1;
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        overrides: [
          todayHomeProvider.overrideWith(
            () => FakeTodayHome(sampleDayWithTriage()),
          ),
          prayerHorizonProvider.overrideWith(FixedHorizon.new),
          regimenStackControllerProvider.overrideWith(
            () => FixedRegimenStackController(emptyRegimenState()),
          ),
          supervisorProposalsProvider.overrideWith(
            () => FixedSupervisorProposals(samplePopulated()),
          ),
        ],
        home: Scaffold(body: TodayScreen(now: fixtureNow)),
      ),
    );
    await _settle(tester);

    final cards =
        find.byType(LifeOsSurface).evaluate().length +
        find.byType(HeroHighlightCard).evaluate().length;
    expect(cards, lessThanOrEqualTo(4));
    expect(find.byType(PendingTriageBanner), findsOneWidget);

    await tester.tap(find.text('Pending triage'));
    await _settle(tester);
    expect(find.text('1 schedule proposal to review'), findsNothing);
    expect(find.text('2 schedule proposals to review'), findsOneWidget);
    await _capture('today_banner_dark_en');

    await tester.tap(find.text('2 schedule proposals to review'));
    await _settle(tester);
    expect(find.text('Schedule proposals'), findsOneWidget);
    await _capture('today_sheet_open_dark_en');
  });

  testWidgets('Coach proposal card and War Room queue render', (tester) async {
    final coachState = samplePopulated(
      proposals: [
        sampleProposal(
          id: 'coach-proposal-1',
          title: 'Shift deep work',
          sourceModule: 'ai_coach',
          start: DateTime(2026, 12, 17, 10),
          end: DateTime(2026, 12, 17, 11),
          rationale: null,
          cognitiveProfile: 'deep_creative',
        ),
      ],
    );
    await _render(
      tester,
      'proposal_card_dark_en',
      home: const Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: SupervisorProposalCard(
                card: SupervisorProposalCardView(
                  title: 'Shift deep work',
                  summary: 'Move the 9:00 block to 10:00 on Tuesday.',
                ),
              ),
            ),
          ),
        ),
      ),
      overrides: [
        supervisorProposalsProvider.overrideWith(
          () => FixedSupervisorProposals(coachState),
        ),
      ],
      surface: const Size(390, 520),
    );

    await _render(
      tester,
      'war_room_queue_dark_en',
      home: const WarRoomScreen(),
      overrides: [
        warRoomControllerProvider.overrideWith(
          () => FixedWarRoomController(
            warRoomPopulated(section: WarRoomSection.today),
          ),
        ),
        supervisorProposalsProvider.overrideWith(
          () => FixedSupervisorProposals(warRoomSupervisor()),
        ),
      ],
      surface: const Size(1440, 1400),
    );
    await _render(
      tester,
      'war_room_queue_dark_rtl_ar',
      home: const WarRoomScreen(),
      overrides: [
        warRoomControllerProvider.overrideWith(
          () => FixedWarRoomController(
            warRoomPopulated(section: WarRoomSection.today),
          ),
        ),
        supervisorProposalsProvider.overrideWith(
          () => FixedSupervisorProposals(warRoomSupervisor()),
        ),
      ],
      locale: const Locale('ar'),
      surface: const Size(1440, 1400),
    );
  });

  testWidgets('live sheet actions run against the gateway', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    final store = await memoryScopedStore();
    final gateway = FakeSupervisorGateway();
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: _sheetHome(),
        overrides: [
          supervisorGatewayProvider.overrideWithValue(gateway),
          scopedCacheStoreProvider.overrideWith((ref) async => store),
        ],
      ),
    );
    await _settle(tester);
    expect(find.text('1 of 2'), findsOneWidget);

    await tester.tap(find.text('Approve & Add to Calendar'));
    await _settle(tester);
    expect(gateway.approveCalls, ['proposal-1']);
    expect(find.text('1 of 1'), findsOneWidget);
    await _capture('sheet_after_approve_dark_en');

    await tester.tap(find.text('Shift Time'));
    await _settle(tester);
    expect(gateway.shiftCalls, ['proposal-2']);

    await tester.tap(find.text('Dismiss'));
    await _settle(tester);
    expect(gateway.dismissCalls, ['shifted-proposal-2']);
    expect(find.text('No schedule proposals right now'), findsOneWidget);

    await tester.tap(find.text('Rebalance my day'));
    await _settle(tester);
    expect(gateway.rebalanceCalls, 1);
    expect(find.text('Day Rebalance Plan'), findsOneWidget);
    await _capture('sheet_after_rebalance_dark_en');
  });

  testWidgets('loopback supervisor contract round-trip (network evidence)', (
    tester,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final records = <Map<String, Object?>>[];
    Map<String, Object?> proposalJson(
      String id,
      String status, {
      String start = '2026-12-17T14:15:00Z',
      String end = '2026-12-17T15:15:00Z',
    }) => {
      'id': id,
      'source_module': 'finance',
      'title': 'Schedule Car Oil Change & Inspection',
      'cognitive_profile': 'physical_errand',
      'proposed_start': start,
      'proposed_end': end,
      'rationale': 'Post-Asr free gap · low cognitive energy needed.',
      'status': status,
    };
    final sub = server.listen((request) async {
      final raw = await utf8.decoder.bind(request).join();
      final path = request.uri.path;
      final method = request.method;
      final query = request.uri.query;
      var status = 200;
      Object? body;
      if (method == 'GET' && path == '/api/v1/calendar/proposals') {
        body = {
          'proposals': [proposalJson('proposal-1', 'pending')],
        };
      } else if (method == 'POST' &&
          path == '/api/v1/calendar/proposals/proposal-1/approve') {
        body = {
          'proposal': proposalJson('proposal-1', 'approved')
            ..['lifeos_event_id'] = 'lifeos:loopback-1',
          'event': {
            'all_day': false,
            'end': '2026-12-17T15:15:00Z',
            'is_owned': true,
            'lifeos_event_id': 'lifeos:loopback-1',
            'provider_event_id': 'evt-1',
            'start': '2026-12-17T14:15:00Z',
            'title': 'Schedule Car Oil Change & Inspection',
          },
        };
      } else if (method == 'POST' &&
          path == '/api/v1/calendar/proposals/proposal-1/shift') {
        body = {
          'candidates': <Object?>[],
          'previous_proposal_id': 'proposal-1',
          'previous_status': 'shifted',
          'proposal': proposalJson(
            'proposal-shifted',
            'pending',
            start: '2026-12-18T14:15:00Z',
            end: '2026-12-18T15:15:00Z',
          ),
        };
      } else if (method == 'POST' &&
          path == '/api/v1/calendar/proposals/proposal-shifted/dismiss') {
        body = proposalJson('proposal-shifted', 'dismissed');
      } else if (method == 'POST' && path == '/api/v1/calendar/rebalance') {
        body = {
          'triggered': true,
          'reason': 'An urgent meeting collided with your slot.',
          'shifts': [
            {
              'previous_proposal_id': 'proposal-1',
              'proposal': proposalJson(
                'proposal-rebalanced',
                'pending',
                start: '2026-12-19T14:15:00Z',
                end: '2026-12-19T15:15:00Z',
              ),
            },
          ],
        };
      } else {
        status = 404;
        body = {
          'type': 'about:blank',
          'title': 'Not Found',
          'status': 404,
          'detail': 'unknown route',
          'instance': path,
          'code': 'not_found',
        };
      }
      request.response.statusCode = status;
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(body));
      await request.response.close();
      records.add({
        'method': method,
        'path': path + (query.isEmpty ? '' : '?$query'),
        'idempotencyKey': request.headers.value('idempotency-key'),
        'requestBody': raw,
        'status': status,
        'responseBody': jsonEncode(body),
      });
    });

    final dio = Dio(
      BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'),
    );
    final gateway = DioSupervisorGateway(dio);
    final pending = await gateway.listPending();
    expect(pending.single.id, 'proposal-1');
    final outcome = await gateway.approve('proposal-1');
    expect(outcome.proposal.status, 'approved');
    expect(outcome.event?.lifeosEventId, 'lifeos:loopback-1');
    final shifted = await gateway.shift('proposal-1');
    expect(shifted.id, 'proposal-shifted');
    final dismissed = await gateway.dismiss('proposal-shifted');
    expect(dismissed.status, 'dismissed');
    final plan = await gateway.rebalance(date: DateTime(2026, 12, 17));
    expect(plan.triggered, isTrue);
    expect(plan.shifts.single.proposal.id, 'proposal-rebalanced');

    expect(records, hasLength(5));
    final approveRecord = records[1];
    expect(
      approveRecord['idempotencyKey'],
      'supervisor-approve-proposal-1',
    );
    expect(records[0]['path'], '/api/v1/calendar/proposals?status=pending');
    expect(records[4]['requestBody'], '{"date":"2026-12-17"}');
    print('TASK502_NETWORK ${jsonEncode(records)}');

    await sub.cancel();
    await server.close(force: true);
  });
}
