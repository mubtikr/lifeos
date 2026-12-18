// Device walkthrough for TASK-404: the Future Self Coach tab rendered from the
// app's own pixels on Android (Genymotion), iOS Simulator and macOS
// (Doc 09 Guard 2) in Dark EN, Light EN and Dark RTL AR — all five states
// (loading, empty, populated, offline, error) plus the inline cards and a real
// coach send — and a real network round-trip of DioFutureSelfGateway against a
// loopback HTTP server capturing actual requests/responses (Doc 09 v3.5).
//
// The repository is stubbed through a provider override so the screenshot run
// needs no backend; tokens, fonts, widgets and state switches are the real
// shipped code.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/future_self/application/coach_controller.dart';
import 'package:lifeos_app/features/future_self/application/future_self_controller.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/presentation/future_self_screen.dart';
import 'package:lifeos_app/features/memory_filmstrip/application/filmstrip_controller.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

class _FixedController extends FutureSelfController {
  _FixedController(this.value);

  final FutureSelfState value;

  @override
  Future<FutureSelfState> build() async => value;
}

class _FixedCoachThread extends CoachThread {
  _FixedCoachThread(this.value);

  final CoachThreadState value;

  @override
  CoachThreadState build() => value;
}

class _FixedFilmstrip extends Filmstrip {
  @override
  Future<FilmstripState> build() async => const FilmstripEmpty();
}

class _FakeGateway implements FutureSelfGateway {
  _FakeGateway({this.reply});

  final CoachMessageView? reply;
  int _calls = 0;

  CoachMessageView _response() =>
      reply ??
      const CoachMessageView(
        id: 'coach-device-1',
        role: CoachRole.coach,
        text: 'Focus on one highlight: ship the System 2 gateway.',
        cards: [
          AcquisitionRoiCardView(
            freeOption: 'Free persuasion guide',
            paidOption: 'Course — 500 EGP',
            budgetCheck: 'Within the learning budget',
          ),
        ],
      );

  @override
  Future<FutureSelfSnapshot> fetchSnapshot() async => _snapshot();

  @override
  Future<CoachMessageView> sendCoachMessage(String message) async =>
      _response();

  @override
  Stream<CoachStreamEvent> streamCoachTurn(CoachTurnRequest request) async* {
    _calls += 1;
    yield CoachDoneEvent(message: _response());
  }

  @override
  Future<List<CoachThreadSummary>> fetchThreads() async => const [];

  @override
  Future<CoachMessagePage> fetchThreadMessages(
    String threadId, {
    String? cursor,
  }) async => CoachMessagePage(threadId: threadId, messages: const []);

  @override
  Future<CoachMessagePage?> fetchLatestThread() async => null;

  @override
  Future<void> deleteThread(String threadId) async {}

  @override
  Future<CoachQuotaView?> fetchQuota() async => null;

  @override
  Future<void> saveProfile(ProfileUpdate update) async {}

  @override
  Future<void> saveGoals(GoalsUpdate update) async {}

  @override
  Future<void> confirmMcpApproval(String approvalId) async {}

  @override
  Future<void> denyMcpApproval(String approvalId) async {}

  @override
  Future<WeeklyReviewRunResult> runWeeklyReview() async =>
      WeeklyReviewRunResult(
        completed: true,
        message: 'Weekly review ready ($_calls).',
      );

  @override
  Future<WeeklyReviewRunResult?> fetchLatestWeeklyReview() async => null;
}

FutureSelfSnapshot _snapshot() => const FutureSelfSnapshot(
  antiVision: 'A scattered year of doom-scrolling and missed Fajr mornings.',
  visionStatements: [
    'Build a calm, focused company while keeping my health and faith first.',
    'أعيش حياة متوازنة بين العمل والصحة والأسرة.',
  ],
  goals: [
    GoalNode(
      id: 'goal-vision',
      title: 'Business Launch Season',
      pillarKey: 'business',
      hierarchyLevel: 0,
    ),
    GoalNode(
      id: 'goal-mission',
      title: 'Ship the LifeOS System 2 gateway',
      pillarKey: 'career',
      hierarchyLevel: 1,
      parentId: 'goal-vision',
      metricCurrent: '35',
      metricTarget: '100',
    ),
    GoalNode(
      id: 'goal-finance',
      title: 'Grow the 3-month runway',
      pillarKey: 'finance',
      hierarchyLevel: 2,
      parentId: 'goal-mission',
      metricCurrent: '12000.0000',
      metricTarget: '30000.0000',
    ),
  ],
);

CoachMessageView _coachReply() => const CoachMessageView(
  id: 'coach-1',
  role: CoachRole.coach,
  text: 'Here is your plan and this week’s review.',
  cards: [
    AcquisitionRoiCardView(
      freeOption: 'Free persuasion guide',
      paidOption: 'Course — 500 EGP',
      budgetCheck: 'Within the learning budget',
    ),
    WeeklyScorecardCardView(
      headline: 'A steady week: deep work held.',
      pillarMomentum: [
        PillarMomentumView(pillar: 'deen', momentum: 86),
        PillarMomentumView(pillar: 'health', momentum: 72),
        PillarMomentumView(pillar: 'finance', momentum: 64),
        PillarMomentumView(pillar: 'family', momentum: 58),
        PillarMomentumView(pillar: 'growth', momentum: 77),
        PillarMomentumView(pillar: 'business', momentum: 61),
      ],
      memoryStripDays: 5,
    ),
    SupervisorProposalCardView(
      title: 'Shift deep work',
      summary: 'Move the 9:00 block to 10:00 on Tuesday.',
    ),
    McpApprovalCardView(
      server: 'chess',
      tool: 'log_game',
      arguments: {'result': 'win'},
      readOnly: false,
    ),
  ],
);

List<CoachMessageView> _thread() => const [
  CoachMessageView(
    id: 'user-1',
    role: CoachRole.user,
    text: 'How did my week look?',
  ),
];

Widget _app({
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
      home: const FutureSelfScreen(),
      debugShowCheckedModeBanner: false,
    ),
  ),
);

Future<void> _settle(WidgetTester tester, [int frames = 10]) async {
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
    'TASK404_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  required FutureSelfState state,
  CoachThreadState? thread,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  bool sendChat = false,
}) async {
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      overrides: [
        futureSelfControllerProvider.overrideWith(
          () => _FixedController(state),
        ),
        if (thread != null)
          coachThreadProvider.overrideWith(() => _FixedCoachThread(thread)),
        filmstripProvider.overrideWith(_FixedFilmstrip.new),
        futureSelfGatewayProvider.overrideWithValue(
          _FakeGateway(reply: _coachReply()),
        ),
      ],
      brightness: brightness,
      locale: locale,
    ),
  );
  await _settle(tester);
  if (sendChat) {
    await tester.enterText(
      find.byKey(const ValueKey<String>('future-self-coach-input')),
      'Am I on track?',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('future-self-coach-send')),
    );
    await _settle(tester, 8);
  }
  await _capture(name);
}

// ------------------------------------------------------- loopback contract

Map<String, Object?> _profileWire() => {
  'id': 'user-1',
  'anti_vision_narrative': 'A scattered year.',
  'vision_3yr': {'business': 'Build a calm company'},
  'identity_statements': ['I ship daily'],
  'reality_audit': <String, Object?>{},
  'updated_at': '2026-12-17T00:00:00Z',
};

List<Map<String, Object?>> _goalsWire() => [
  {
    'id': 'goal-1',
    'parent_id': null,
    'pillar_key': 'business',
    'hierarchy_level': 1,
    'title': 'Ship System 2',
    'metric_current': '35',
    'metric_target': '100',
    'metric_source_type': 'manual',
  },
];

Map<String, Object?> _coachWire() => {
  'message': 'Here is your weekly review.',
  'cards': [
    {
      'kind': 'weekly_scorecard',
      'headline': 'Steady week',
      'pillar_momentum': [
        {'pillar': 'health', 'momentum': 72.5},
      ],
      'memory_strip_days': 7,
    },
    {
      'kind': 'mcp_approval',
      'server': 'chess',
      'tool': 'log_game',
      'arguments': {'result': 'win'},
      'read_only': false,
    },
  ],
};

Future<void> _runGatewayNetworkCapture() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final records = <Map<String, Object?>>[];
  final subscription = server.listen((request) async {
    final bodyText = await utf8.decoder.bind(request).join();
    final path = request.uri.path;
    final method = request.method;
    var responseBody = '';
    int status;
    if (method == 'GET' && path == '/api/v1/identity/profile') {
      status = 200;
      responseBody = jsonEncode(_profileWire());
    } else if (method == 'GET' && path == '/api/v1/identity/goals') {
      status = 200;
      responseBody = jsonEncode(_goalsWire());
    } else if (method == 'POST' && path == '/api/v1/ai/coach/messages') {
      status = 200;
      responseBody = jsonEncode(_coachWire());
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
      'path': path,
      'requestBody': bodyText.isEmpty ? null : bodyText,
      'status': status,
      'responseBody': responseBody,
    });
  });
  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
  final gateway = DioFutureSelfGateway(dio);
  final snapshot = await gateway.fetchSnapshot();
  final reply = await gateway.sendCoachMessage('Call me on +20 100 123 4567');
  await subscription.cancel();
  await server.close(force: true);
  final summary = {
    'records': records,
    'goal': snapshot.goals.single.title,
    'reply': reply.text,
    'cards': reply.cards.length,
  };
  print('TASK404_NETWORK ${jsonEncode(summary)}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'TASK-404 Future Self Coach: states + cards + chat send (device pixels)',
    (tester) async {
      const emptyThread = CoachThreadState();
      await _render(
        tester,
        name: '01-populated_dark_en',
        state: FutureSelfPopulated(snapshot: _snapshot(), thread: const []),
        thread: emptyThread,
        sendChat: true,
      );
      await _render(
        tester,
        name: '02-populated_light_en',
        state: FutureSelfPopulated(snapshot: _snapshot(), thread: const []),
        thread: emptyThread,
        brightness: Brightness.light,
      );
      await _render(
        tester,
        name: '03-populated_dark_rtl_ar',
        state: FutureSelfPopulated(snapshot: _snapshot(), thread: const []),
        thread: emptyThread,
        locale: const Locale('ar'),
      );
      await _render(
        tester,
        name: '04-chat_cards_dark_en',
        state: FutureSelfPopulated(
          snapshot: _snapshot(),
          thread: _thread(),
        ),
        thread: CoachThreadState(messages: [..._thread(), _coachReply()]),
      );
      await _render(
        tester,
        name: '05-loading_dark_en',
        state: const FutureSelfLoading(),
      );
      await _render(
        tester,
        name: '06-empty_dark_en',
        state: const FutureSelfEmpty(),
      );
      await _render(
        tester,
        name: '07-offline_dark_en',
        state: FutureSelfOffline(
          snapshot: _snapshot(),
          thread: _thread(),
        ),
        thread: CoachThreadState(messages: _thread()),
      );
      await _render(
        tester,
        name: '08-error_dark_en',
        state: const FutureSelfError(),
      );
      await _runGatewayNetworkCapture();
    },
  );
}
