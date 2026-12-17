// Device walkthrough for TASK-405: the macOS 3-Column Strategy War Room
// rendered from the app's own pixels on Android (Genymotion), iOS Simulator
// and macOS (Doc 09 Guard 2) at 1440×900, in Dark EN, Light EN and Dark RTL
// AR — including all five states, the Cmd+K Command Palette, the Memory
// Timeline and ClickUp Workspaces sections and the sub-1024px notice — plus a
// real network round-trip of the Dio-backed WarRoomGateway against a loopback
// HTTP server capturing actual requests/responses (Doc 09 v3.5).
//
// The controller is stubbed through a provider override so the screenshot run
// needs no backend; tokens, fonts, widgets and state switches are the real
// shipped code.
// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/data/war_room_gateway.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/presentation/war_room_screen.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

GlobalKey _rootKey = GlobalKey();

class _FixedController extends WarRoomController {
  _FixedController(this.value);

  final WarRoomState value;

  @override
  Future<WarRoomState> build() async => value;
}

class _PendingController extends WarRoomController {
  @override
  Future<WarRoomState> build() => Completer<WarRoomState>().future;
}

final DateTime _today = DateTime(2026, 12, 17);

WarRoomDay _day({
  required DateTime date,
  int deep = 5400,
  int maintenance = 1800,
  int drift = 1200,
  List<WarRoomPrayerAnchor> prayers = const [
    WarRoomPrayerAnchor(name: 'fajr', status: 'ontime'),
    WarRoomPrayerAnchor(name: 'dhuhr', status: 'congregation'),
  ],
}) => WarRoomDay(
  date: date,
  deepWorkSec: deep,
  workMaintenanceSec: maintenance,
  driftSec: drift,
  totalSec: deep + maintenance + drift,
  highlight: const WarRoomHighlight(
    title: 'Ship Shelvo Auth',
    category: 'satisfaction',
  ),
  prayers: prayers,
);

List<WarRoomDay> _week() => [
  for (var offset = 6; offset >= 0; offset--)
    _day(
      date: _today.subtract(Duration(days: offset)),
      deep: 3600 + ((6 - offset) * 900),
      drift: 600 + ((offset % 3) * 600),
    ),
];

const _inspector = WarRoomInspectorData(
  briefingMessage:
      'Deep work is peaking before Asr — protect the checkout flow block.',
  linkedNotes: [
    WarRoomLinkedNote(
      title: 'The Effective Executive',
      subtitle: 'book · knowledge',
    ),
    WarRoomLinkedNote(
      title: 'User prefers focused mornings before 10:00',
      subtitle: 'highlight',
      source: 'memory',
    ),
  ],
  latestReview: WarRoomStrategyReview(
    weekStart: '2026-12-14',
    message: 'Two of three highlights landed; drift spiked Thursday.',
    cardCount: 3,
  ),
  clickupTasks: [
    WarRoomClickUpTask(
      title: 'Ship Shelvo Auth',
      workspaceTag: 'Work',
      status: 'in_progress',
    ),
    WarRoomClickUpTask(
      title: 'Review Q1 budget',
      workspaceTag: 'Private',
      status: 'open',
    ),
  ],
);

WarRoomPopulated _populated({
  WarRoomSection section = WarRoomSection.weeklyWarRoom,
  bool offline = false,
  bool paletteOpen = false,
}) {
  final week = _week();
  return WarRoomPopulated(
    day: week.last,
    week: week,
    inspector: _inspector,
    section: section,
    offline: offline,
    paletteOpen: paletteOpen,
  );
}

Widget _app({
  required WarRoomState? state,
  bool loading = false,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  key: UniqueKey(),
  overrides: [
    if (loading)
      warRoomControllerProvider.overrideWith(_PendingController.new)
    else
      warRoomControllerProvider.overrideWith(
        () => _FixedController(state!),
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
      home: const WarRoomScreen(),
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
    'TASK405_SCREENSHOT $name ${base64Encode(bytes!.buffer.asUint8List())}',
  );
}

Future<void> _render(
  WidgetTester tester, {
  required String name,
  WarRoomState? state,
  bool loading = false,
  Brightness brightness = Brightness.dark,
  Locale locale = const Locale('en'),
  Size surface = const Size(
    WarRoomLayout.goldenWidth,
    WarRoomLayout.goldenHeight,
  ),
}) async {
  tester.view
    ..physicalSize = surface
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

// ------------------------------------------------------- loopback contract

Map<String, Object?> _summaryWire() => {
  'date': '2026-12-17',
  'deep_work_sec': 5400,
  'work_maintenance_sec': 1800,
  'drift_sec': 1200,
  'other_sec': 0,
  'total_sec': 8400,
  'laser': null,
  'highlight': {
    'id': 'hl-1',
    'date': '2026-12-17',
    'title': 'Ship Shelvo Auth',
    'category': 'satisfaction',
    'scheduled_start': '2026-12-17T08:00:00Z',
    'scheduled_end': '2026-12-17T10:00:00Z',
    'status': 'locked',
    'blocker_tag': null,
    'version': 1,
    'completed_at': null,
    'updated_at': '2026-12-17T08:00:00Z',
  },
};

Future<void> _runGatewayNetworkCapture() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final records = <Map<String, Object?>>[];
  final subscription = server.listen((request) async {
    await utf8.decoder.bind(request).join();
    final path = request.uri.path;
    final method = request.method;
    var status = 200;
    Object? body = {};
    if (method == 'GET' && path == '/api/v1/telemetry/sessions/summary') {
      body = _summaryWire();
    } else if (method == 'GET' && path == '/api/v1/spiritual/prayer-logs') {
      body = [
        {
          'id': 'pl-1',
          'date': '2026-12-17',
          'prayer_name': 'fajr',
          'status': 'ontime',
          'created_at': '2026-12-17T05:10:00Z',
        },
      ];
    } else if (method == 'GET' && path == '/api/v1/ai/briefing') {
      body = {
        'message': 'Deep work is peaking before Asr.',
        'cards': <Object>[],
      };
    } else if (method == 'GET' && path == '/api/v1/ai/weekly-review/latest') {
      body = {
        'week_start': '2026-12-14',
        'message': 'Two of three highlights landed.',
        'cards': [
          {'type': 'scorecard'},
          {'type': 'pattern'},
        ],
      };
    } else if (method == 'POST' && path == '/api/v1/ai/weekly-review/run') {
      body = {
        'status': 'completed',
        'review': {
          'week_start': '2026-12-14',
          'message': 'Two of three highlights landed.',
          'cards': [
            {'type': 'scorecard'},
          ],
        },
      };
    } else if (method == 'GET' && path == '/api/v1/knowledge/items') {
      body = [
        {'id': 'k-1', 'item_type': 'book', 'title': 'The Effective Executive'},
      ];
    } else if (method == 'GET' && path == '/api/v1/memory/facts') {
      body = [
        {
          'id': 'f-1',
          'pillar_key': 'highlight',
          'fact_text': 'User prefers focused mornings before 10:00',
        },
      ];
    } else if (method == 'GET' && path == '/api/v1/connectors/external-tasks') {
      body = {
        'tasks': [
          {
            'id': 't-1',
            'connector_id': 'c-1',
            'workspace_tag': 'Work',
            'external_id': 'cu-1',
            'pillar_key': 'highlight',
            'title': 'Ship Shelvo Auth',
            'due_at': '2026-12-18T12:00:00Z',
            'status': 'in_progress',
            'updated_at': '2026-12-17T08:00:00Z',
          },
        ],
      };
    } else {
      status = 404;
      body = {'detail': 'not found'};
    }
    request.response.statusCode = status;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(body));
    await request.response.close();
    records.add({
      'method': method,
      'path':
          request.uri.path +
          (request.uri.query.isEmpty ? '' : '?${request.uri.query}'),
      'status': status,
      'responseBody': jsonEncode(body),
    });
  });
  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
  final gateway = WarRoomGateway(dio);
  final day = await gateway.fetchDay(_today);
  if (day.deepWorkSec != 5400 || day.prayers.length != 1) {
    throw StateError('day parse failed');
  }
  if (day.highlight?.title != 'Ship Shelvo Auth') {
    throw StateError('highlight parse failed');
  }
  final inspector = await gateway.fetchInspector();
  if (inspector.latestReview?.weekStart != '2026-12-14' ||
      inspector.linkedNotes.length != 2 ||
      inspector.clickupTasks.length != 1) {
    throw StateError('inspector parse failed');
  }
  await gateway.runWeeklyReview();
  await subscription.cancel();
  await server.close(force: true);
  print('TASK405_NETWORK ${jsonEncode(records)}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('TASK-405 War Room: states + sections (device pixels)', (
    tester,
  ) async {
    await _render(
      tester,
      name: '01-populated_week_dark_en',
      state: _populated(),
    );
    await _render(
      tester,
      name: '02-populated_day_light_en',
      state: _populated(section: WarRoomSection.today),
      brightness: Brightness.light,
    );
    await _render(
      tester,
      name: '03-populated_week_dark_rtl_ar',
      state: _populated(),
      locale: const Locale('ar'),
    );
    await _render(
      tester,
      name: '04-palette_open_dark_en',
      state: _populated(paletteOpen: true),
    );
    await _render(
      tester,
      name: '05-memory_timeline_dark_en',
      state: _populated(section: WarRoomSection.memoryTimeline),
    );
    await _render(
      tester,
      name: '06-clickup_workspaces_dark_en',
      state: _populated(section: WarRoomSection.clickupWorkspaces),
    );
  });

  testWidgets('TASK-405 War Room: five states + min-width notice', (
    tester,
  ) async {
    await _render(tester, name: '07-loading_dark_en', loading: true);
    await _render(
      tester,
      name: '08-empty_dark_en',
      state: const WarRoomEmpty(),
    );
    await _render(
      tester,
      name: '09-error_dark_en',
      state: const WarRoomError(),
    );
    await _render(
      tester,
      name: '10-offline_dark_en',
      state: _populated(offline: true),
    );
    await _render(
      tester,
      name: '11-min_width_notice_dark_en',
      state: _populated(),
      surface: const Size(900, 900),
    );
  });

  testWidgets('TASK-405 WarRoomGateway loopback network capture', (
    tester,
  ) async {
    await _runGatewayNetworkCapture();
  });
}
