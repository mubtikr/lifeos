// Device walkthrough for TASK-505B: Sensory Ambient Intelligence UI —
// rendered from the app's own pixels on Android (Genymotion), iOS Simulator
// and macOS (Doc 09 Guard 2), in Dark EN, Light EN, Dark RTL AR and 1.3×
// Dynamic Type, covering Sensory Nodes (populated, empty, offline, error,
// loading), the ambient privacy kill switch, post-meeting promise triage with
// 1-tap approval, the 3-line HUD brief, mute schedules and the Deen & Relations
// Brief action, plus a real loopback network round-trip of the Dio-backed
// SensoryGateway covering all nine endpoints (Doc 09 v3.5).
//
// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/sensory/application/sensory_controller.dart';
import 'package:lifeos_app/features/sensory/data/sensory_gateway.dart';
import 'package:lifeos_app/features/sensory/domain/sensory_models.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/ambient_privacy_kill_switch_pill.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/hud_brief_card.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/post_meeting_triage_card.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/sensory_nodes_panel.dart';
import 'package:lifeos_app/features/spiritual_relations/application/deen_relations_controller.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/deen_relations_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../test/sensory/sensory_support.dart';
import '../test/spiritual_relations/task401_support.dart';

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
  final dir = Directory('${Directory.systemTemp.path}/task505b_shots')
    ..createSync(recursive: true);
  final file = File('${dir.path}/$name.png')..writeAsBytesSync(bytes);
  print('TASK505B_SHOT ${file.path} ${bytes.length}');
  final encoded = base64Encode(bytes);
  const chunk = 700;
  for (var offset = 0; offset < encoded.length; offset += chunk) {
    final end = offset + chunk > encoded.length
        ? encoded.length
        : offset + chunk;
    print(
      'TASK505B_B64 $name ${offset ~/ chunk} '
      '${encoded.substring(offset, end)}',
    );
  }
  print('TASK505B_B64_END $name');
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

Widget _padded(Widget child) => Scaffold(
  body: SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
      child: child,
    ),
  ),
);

Widget _sheet(Widget child) => Scaffold(
  body: Align(
    alignment: AlignmentDirectional.bottomCenter,
    child: SizedBox(width: 390, child: child),
  ),
);

Future<void> _render(
  WidgetTester tester,
  String name, {
  required Widget home,
  List<Object> overrides = const [],
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  Size surface = const Size(390, 844),
  double textScale = 1,
  Future<void> Function()? act,
  bool settle = true,
}) async {
  tester.view
    ..physicalSize = surface
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  _rootKey = GlobalKey();
  await tester.pumpWidget(
    _app(
      home: home,
      overrides: overrides,
      brightness: brightness,
      locale: locale,
    ),
  );
  if (act != null) await act();
  if (settle) {
    await _settle(tester);
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
  }
  expect(tester.takeException(), isNull, reason: name);
  await _capture(name);
  tester.platformDispatcher.clearTextScaleFactorTestValue();
}

SensoryDeviceDto _deviceFrom({
  required String id,
  required String name,
  required String modality,
  required String status,
  List<MuteScheduleDto>? schedules,
}) => SensoryDeviceDto(
  id: id,
  deviceName: name,
  modality: modality,
  status: status,
  muteSchedules: schedules ?? const [],
  createdAt: DateTime.utc(2026, 12, 18, 9),
  updatedAt: DateTime.utc(2026, 12, 18, 9),
);

List<MuteScheduleDto> _schedulesFrom(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (item is Map)
        MuteScheduleDto(
          label: (item['label'] as String?) ?? 'Focus',
          startMinute: (item['start_minute'] as num?)?.toInt() ?? 0,
          endMinute: (item['end_minute'] as num?)?.toInt() ?? 0,
          days: [
            for (final day in (item['days'] as List? ?? const []))
              if (day is num) day.toInt(),
          ],
        ),
  ];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Sensory Nodes renders every state and 3 variants', (
    tester,
  ) async {
    FakeSensoryGateway populated(bool streaming) => FakeSensoryGateway(
      dashboard: streaming
          ? streamingSensoryDashboard()
          : sampleSensoryDashboard(),
      proposals: sampleProposals(),
    );

    await _render(
      tester,
      'nodes_populated_dark_en',
      home: _padded(const SensoryNodesPanel()),
      overrides: [
        sensoryGatewayProvider.overrideWithValue(populated(false)),
      ],
      surface: const Size(390, 2400),
    );
    await _render(
      tester,
      'nodes_populated_light_en',
      home: _padded(const SensoryNodesPanel()),
      overrides: [
        sensoryGatewayProvider.overrideWithValue(populated(false)),
      ],
      brightness: Brightness.light,
      surface: const Size(390, 2400),
    );
    await _render(
      tester,
      'nodes_populated_dark_rtl_ar',
      home: _padded(const SensoryNodesPanel()),
      overrides: [
        sensoryGatewayProvider.overrideWithValue(populated(false)),
      ],
      locale: const Locale('ar'),
      surface: const Size(390, 2400),
    );
    await _render(
      tester,
      'nodes_populated_dark_rtl_ar_t13',
      home: _padded(const SensoryNodesPanel()),
      overrides: [
        sensoryGatewayProvider.overrideWithValue(populated(false)),
      ],
      locale: const Locale('ar'),
      textScale: 1.3,
      surface: const Size(390, 2900),
    );
    await _render(
      tester,
      'nodes_empty_dark_en',
      home: _padded(const SensoryNodesPanel()),
      overrides: [
        sensoryGatewayProvider.overrideWithValue(FakeSensoryGateway()),
      ],
      surface: const Size(390, 1200),
    );
    await _render(
      tester,
      'nodes_error_dark_en',
      home: _padded(const SensoryNodesPanel()),
      overrides: [
        sensoryGatewayProvider.overrideWithValue(
          FakeSensoryGateway()
            ..fetchError = const SensoryFailure(
              'offline',
              kind: SensoryFailureKind.offline,
            ),
        ),
      ],
      surface: const Size(390, 700),
    );
    final loadingGateway = FakeSensoryGateway(
      dashboard: sampleSensoryDashboard(),
      proposals: sampleProposals(),
    )..fetchGate = Completer<void>();
    await _render(
      tester,
      'nodes_loading_dark_en',
      home: _padded(const SensoryNodesPanel()),
      overrides: [
        sensoryGatewayProvider.overrideWithValue(loadingGateway),
      ],
      settle: false,
    );
    loadingGateway.fetchGate?.complete();
    await _settle(tester);

    final offlineGateway = FakeSensoryGateway(
      dashboard: sampleSensoryDashboard(),
      proposals: sampleProposals(),
    );
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: _padded(const SensoryNodesPanel()),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(offlineGateway),
        ],
      ),
    );
    await _settle(tester);
    offlineGateway.fetchError = const SensoryFailure(
      'offline',
      kind: SensoryFailureKind.offline,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SensoryNodesPanel)),
    );
    await container.read(sensoryControllerProvider.notifier).refresh();
    await _settle(tester);
    expect(find.byType(OfflineBanner), findsOne);
    expect(tester.takeException(), isNull);
    await _capture('nodes_offline_cached_dark_en');
  });

  testWidgets('Ambient privacy kill switch live pill and privacy actions', (
    tester,
  ) async {
    for (final variant in <(String, Brightness, Locale)>[
      ('dark_en', Brightness.dark, const Locale('en')),
      ('light_en', Brightness.light, const Locale('en')),
      ('dark_rtl_ar', Brightness.dark, const Locale('ar')),
    ]) {
      await _render(
        tester,
        'kill_switch_${variant.$1}',
        home: _padded(const AmbientPrivacyKillSwitchPill()),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway(dashboard: streamingSensoryDashboard()),
          ),
        ],
        brightness: variant.$2,
        locale: variant.$3,
        surface: const Size(390, 420),
        settle: false,
      );
    }

    final pauseGateway = FakeSensoryGateway(
      dashboard: streamingSensoryDashboard(),
    );
    tester.view
      ..physicalSize = const Size(390, 420)
      ..devicePixelRatio = 1;
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: _padded(const AmbientPrivacyKillSwitchPill()),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(pauseGateway),
        ],
      ),
    );
    await _settle(tester);
    final pauseButton = find.byKey(const ValueKey('kill-switch-pause'));
    await tester.ensureVisible(pauseButton);
    await _settle(tester, 4);
    await tester.tap(pauseButton);
    await _settle(tester);
    expect(pauseGateway.pauseCalls, 1);
    expect(
      find.byKey(const ValueKey('ambient-privacy-kill-switch')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ambient privacy kill switch forgets the last five minutes', (
    tester,
  ) async {
    final forgetGateway = FakeSensoryGateway(
      dashboard: streamingSensoryDashboard(),
    );
    tester.view
      ..physicalSize = const Size(390, 420)
      ..devicePixelRatio = 1;
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: _padded(const AmbientPrivacyKillSwitchPill()),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(forgetGateway),
        ],
      ),
    );
    await _settle(tester);
    final forgetFinder = find.byKey(const ValueKey('kill-switch-forget'));
    await tester.ensureVisible(forgetFinder);
    await _settle(tester, 4);
    await tester.tap(forgetFinder);
    await _settle(tester);
    expect(forgetGateway.forgetCalls, 1);
    expect(find.textContaining('Wiped the last 5 minutes'), findsOne);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Post-meeting promise triage renders and approves in one tap', (
    tester,
  ) async {
    for (final variant in <(String, Brightness, Locale)>[
      ('dark_en', Brightness.dark, const Locale('en')),
      ('light_en', Brightness.light, const Locale('en')),
      ('dark_rtl_ar', Brightness.dark, const Locale('ar')),
    ]) {
      await _render(
        tester,
        'triage_${variant.$1}',
        home: _padded(const PostMeetingTriageSection()),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway(
              dashboard: emptySensoryDashboard(),
              proposals: sampleProposals(),
            ),
          ),
        ],
        brightness: variant.$2,
        locale: variant.$3,
        surface: const Size(390, 1080),
      );
    }

    final gateway = FakeSensoryGateway(
      dashboard: emptySensoryDashboard(),
      proposals: sampleProposals(),
    );
    tester.view
      ..physicalSize = const Size(390, 1080)
      ..devicePixelRatio = 1;
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: _padded(const PostMeetingTriageSection()),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(gateway),
        ],
      ),
    );
    await _settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('sensory-triage-approve-proposal-owed-1')),
    );
    await _settle(tester);
    expect(gateway.approvedIds, ['proposal-owed-1']);
    expect(
      find.byKey(const ValueKey('sensory-proposal-proposal-owed-1')),
      findsNothing,
    );
    expect(
      find.text('Approved — added to ClickUp with a calendar suggestion.'),
      findsOne,
    );
    expect(tester.takeException(), isNull);
    await _capture('triage_approved_dark_en');
  });

  testWidgets('HUD brief renders populated, empty and RTL variants', (
    tester,
  ) async {
    Future<void> renderBrief(
      String name, {
      required String personId,
      required Map<String, BriefDto> briefs,
      Brightness brightness = Brightness.dark,
      Locale locale = const Locale('en'),
      double textScale = 1,
      String? key,
    }) async {
      await _render(
        tester,
        name,
        home: _sheet(HudBriefSheet(personId: personId)),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(
            FakeSensoryGateway(briefs: briefs),
          ),
        ],
        brightness: brightness,
        locale: locale,
        textScale: textScale,
      );
      if (key != null) {
        expect(find.byKey(ValueKey<String>(key)), findsOne, reason: name);
      }
    }

    await renderBrief(
      'hud_brief_populated_dark_en',
      personId: 'rel-1',
      briefs: {'rel-1': sampleBrief()},
      key: 'hud-brief-card',
    );
    await renderBrief(
      'hud_brief_populated_light_en',
      personId: 'rel-1',
      briefs: {'rel-1': sampleBrief()},
      brightness: Brightness.light,
      key: 'hud-brief-card',
    );
    await renderBrief(
      'hud_brief_populated_dark_rtl_ar',
      personId: 'rel-1',
      briefs: {'rel-1': sampleBrief()},
      locale: const Locale('ar'),
      key: 'hud-brief-card',
    );
    await renderBrief(
      'hud_brief_populated_dark_rtl_ar_t13',
      personId: 'rel-1',
      briefs: {'rel-1': sampleBrief()},
      locale: const Locale('ar'),
      textScale: 1.3,
      key: 'hud-brief-card',
    );
    await renderBrief(
      'hud_brief_empty_dark_en',
      personId: 'rel-empty',
      briefs: {'rel-empty': emptyBrief()},
      key: 'hud-brief-empty',
    );
    await renderBrief(
      'hud_brief_error_dark_en',
      personId: 'missing',
      briefs: const {},
      key: 'hud-brief-error',
    );
  });

  testWidgets('Mute schedules render and save from the nodes panel', (
    tester,
  ) async {
    for (final variant in <(String, Brightness, Locale)>[
      ('dark_en', Brightness.dark, const Locale('en')),
      ('light_en', Brightness.light, const Locale('en')),
      ('dark_rtl_ar', Brightness.dark, const Locale('ar')),
    ]) {
      await _render(
        tester,
        'mute_schedules_${variant.$1}',
        home: _sheet(
          SensoryMuteScheduleSheet(
            device: sampleMicDevice(
              schedules: [sensoryWorkHoursSchedule, sensorySleepHoursSchedule],
            ),
          ),
        ),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(FakeSensoryGateway()),
        ],
        brightness: variant.$2,
        locale: variant.$3,
        surface: const Size(390, 900),
      );
    }

    final gateway = FakeSensoryGateway(
      dashboard: sampleSensoryDashboard(
        devices: [sampleMicDevice()],
        activeSanctuaryReason: null,
      ),
    );
    tester.view
      ..physicalSize = const Size(390, 900)
      ..devicePixelRatio = 1;
    _rootKey = GlobalKey();
    await tester.pumpWidget(
      _app(
        home: _padded(const SensoryNodesPanel()),
        overrides: [
          sensoryGatewayProvider.overrideWithValue(gateway),
        ],
      ),
    );
    await _settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('sensory-edit-schedules-device-mic')),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('sensory-schedule-add-work')));
    await _settle(tester, 4);
    await tester.tap(find.byKey(const ValueKey('sensory-schedule-add-sleep')));
    await _settle(tester, 4);
    await tester.tap(find.byKey(const ValueKey('sensory-schedule-remove-0')));
    await _settle(tester, 4);
    await tester.tap(find.byKey(const ValueKey('sensory-schedule-save')));
    await _settle(tester);
    expect(gateway.updates, hasLength(1));
    final saved = gateway.updates.last.$2.muteSchedules ?? const [];
    expect(saved, hasLength(1));
    expect(saved.single.label, 'Sleep');
    expect(find.text('Mute schedules saved.'), findsOne);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Deen Relations Brief action opens the HUD brief sheet', (
    tester,
  ) async {
    await _render(
      tester,
      'deen_brief_action_dark_en',
      home: const DeenRelationsScreen(),
      overrides: [
        deenRelationsControllerProvider.overrideWith(
          () => FixedDeenRelationsController(samplePopulated()),
        ),
        sensoryGatewayProvider.overrideWithValue(
          FakeSensoryGateway(briefs: {'rel-1': sampleBrief()}),
        ),
      ],
      surface: const Size(390, 2400),
      act: () async {
        await _settle(tester);
        final briefButton = find.byKey(
          const ValueKey('relative-brief-rel-1'),
        );
        await tester.ensureVisible(briefButton);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(briefButton);
      },
    );
    expect(find.byKey(const ValueKey('hud-brief-card')), findsOne);
    expect(find.text('Omar Khaled'), findsOne);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loopback sensory gateway round-trips all nine endpoints', (
    tester,
  ) async {
    final requests = <String>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    Future<void> respond(HttpRequest request, Object body) async {
      final response = request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(body));
      await response.close();
    }

    server.listen((request) async {
      try {
        final path = request.uri.path;
        final method = request.method;
        final raw = await utf8.decoder.bind(request).join();
        final decoded = raw.isEmpty ? null : jsonDecode(raw);
        final body = decoded is Map
            ? decoded.cast<String, Object?>()
            : const <String, Object?>{};
        requests.add(
          '$method ${request.uri.path}'
          '${request.uri.hasQuery ? '?${request.uri.query}' : ''}',
        );
        if (method == 'GET' && path == '/api/v1/sensory/dashboard') {
          await respond(request, sampleSensoryDashboard().toJson());
        } else if (method == 'GET' && path == '/api/v1/sensory/proposals') {
          await respond(request, [
            for (final proposal in sampleProposals()) proposal.toJson(),
          ]);
        } else if (method == 'POST' && path == '/api/v1/sensory/devices') {
          await respond(
            request,
            _deviceFrom(
              id: 'device-new',
              name: (body['device_name'] as String?) ?? 'Kitchen Mic',
              modality: (body['modality'] as String?) ?? 'mic',
              status: 'listening',
              schedules: _schedulesFrom(body['mute_schedules']),
            ).toJson(),
          );
        } else if (method == 'PATCH' &&
            path.startsWith('/api/v1/sensory/devices/')) {
          final id = path.split('/').last;
          await respond(
            request,
            _deviceFrom(
              id: id,
              name: (body['device_name'] as String?) ?? 'Living Room Mic',
              modality: 'mic',
              status:
                  (body['status'] as String?) ??
                  (body.containsKey('mute_schedules') ? 'listening' : 'paused'),
              schedules: _schedulesFrom(body['mute_schedules']),
            ).toJson(),
          );
        } else if (method == 'POST' && path == '/api/v1/sensory/pause') {
          await respond(
            request,
            PrivacyActionDto(
              listeningPaused: true,
              purge: PurgeCountsDto(
                commitmentsWiped: 0,
                eventsWiped: 1,
                factsWiped: 0,
                rawAudioBytesWiped: 2048,
                transcriptsWiped: 1,
              ),
              status: 'paused',
            ).toJson(),
          );
        } else if (method == 'POST' && path == '/api/v1/sensory/resume') {
          await respond(
            request,
            PrivacyActionDto(
              listeningPaused: false,
              purge: PurgeCountsDto(
                commitmentsWiped: 0,
                eventsWiped: 0,
                factsWiped: 0,
                rawAudioBytesWiped: 0,
                transcriptsWiped: 0,
              ),
              status: 'listening',
            ).toJson(),
          );
        } else if (method == 'POST' &&
            path == '/api/v1/sensory/forget-last-5-minutes') {
          await respond(
            request,
            PrivacyActionDto(
              listeningPaused: false,
              purge: PurgeCountsDto(
                commitmentsWiped: 1,
                eventsWiped: 2,
                factsWiped: 1,
                rawAudioBytesWiped: 4096,
                transcriptsWiped: 3,
              ),
              status: 'forgotten',
            ).toJson(),
          );
        } else if (method == 'POST' &&
            path.startsWith('/api/v1/sensory/proposals/') &&
            path.endsWith('/approve')) {
          final id = path.split('/')[5];
          final source = id == sampleWaitingProposal().id
              ? sampleWaitingProposal()
              : sampleOwedProposal(id: id);
          await respond(
            request,
            SensoryProposalDto(
              id: source.id,
              kind: source.kind,
              status: 'approved',
              title: source.title,
              personName: source.personName,
              payload: source.payload,
              commitmentId: 'commitment-${source.id}',
              calendarProposalId: 'calendar-proposal-${source.id}',
              externalTaskId: 'clickup-task-${source.id}',
              approvedAt: DateTime.utc(2026, 12, 18, 9),
              createdAt: source.createdAt,
            ).toJson(),
          );
        } else if (method == 'GET' &&
            path.startsWith('/api/v1/people/') &&
            path.endsWith('/brief')) {
          final personId = path.split('/')[4];
          await respond(request, sampleBrief(personId: personId).toJson());
        } else {
          request.response.statusCode = 404;
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode({'error': 'not found'}));
          await request.response.close();
        }
      } on Object catch (error) {
        request.response.statusCode = 500;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'error': '$error'}));
        await request.response.close();
      }
    });

    final dio = Dio(
      BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'),
    );
    final gateway = DioSensoryGateway(dio);

    final dashboard = await gateway.fetchDashboard();
    expect(dashboard.devices, hasLength(3));
    final proposals = await gateway.fetchProposals(status: 'pending');
    expect(proposals, hasLength(2));
    final registered = await gateway.registerDevice(
      RegisterDeviceRequest(
        deviceName: 'Kitchen Mic',
        modality: 'mic',
        muteSchedules: [sensoryWorkHoursSchedule],
      ),
    );
    expect(registered.deviceName, 'Kitchen Mic');
    expect(registered.muteSchedules, hasLength(1));
    final updated = await gateway.updateDevice(
      'device-mic',
      UpdateDeviceRequest(
        status: 'paused',
        muteSchedules: [sensorySleepHoursSchedule],
      ),
    );
    expect(updated.id, 'device-mic');
    expect(updated.status, 'paused');
    expect(updated.muteSchedules.single.label, 'Sleep');
    final paused = await gateway.pauseListening();
    expect(paused.listeningPaused, isTrue);
    final resumed = await gateway.resumeListening();
    expect(resumed.listeningPaused, isFalse);
    final forgotten = await gateway.forgetLastFiveMinutes();
    expect(forgotten.purge.transcriptsWiped, 3);
    final approved = await gateway.approveProposal('proposal-owed-1');
    expect(approved.status, 'approved');
    expect(approved.commitmentId, 'commitment-proposal-owed-1');
    final brief = await gateway.fetchPersonBrief('rel-1');
    expect(brief.personName, 'Omar Khaled');
    expect(brief.openPromises, hasLength(2));

    expect(
      requests,
      [
        'GET /api/v1/sensory/dashboard',
        'GET /api/v1/sensory/proposals?status=pending',
        'POST /api/v1/sensory/devices',
        'PATCH /api/v1/sensory/devices/device-mic',
        'POST /api/v1/sensory/pause',
        'POST /api/v1/sensory/resume',
        'POST /api/v1/sensory/forget-last-5-minutes',
        'POST /api/v1/sensory/proposals/proposal-owed-1/approve',
        'GET /api/v1/people/rel-1/brief',
      ],
    );
    print('TASK505B_NETWORK ${requests.length} ${requests.join(' | ')}');
    await server.close(force: true);
    expect(tester.takeException(), isNull);
  });
}
