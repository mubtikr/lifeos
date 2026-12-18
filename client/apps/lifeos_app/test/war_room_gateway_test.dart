import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/war_room/data/war_room_gateway.dart';
import 'package:lifeos_app/features/war_room/data/war_room_repository.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';

final DateTime _today = DateTime(2026, 12, 17);

Future<HttpServer> _startServer({void Function(String path)? onPath}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    final path = request.uri.path;
    onPath?.call('${request.method} $path?${request.uri.query}');
    Object? body;
    var status = 200;
    if (path == '/api/v1/telemetry/sessions/summary') {
      body = {
        'date': request.uri.queryParameters['date'] ?? '2026-12-17',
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
          'status': 'locked',
        },
      };
    } else if (path == '/api/v1/spiritual/prayer-logs') {
      body = [
        {'prayer_name': 'fajr', 'status': 'ontime'},
        {'prayer_name': 'dhuhr', 'status': 'congregation'},
      ];
    } else if (path == '/api/v1/ai/briefing') {
      body = {
        'message': 'Protect the checkout flow block.',
        'cards': <Object>[],
      };
    } else if (path == '/api/v1/ai/weekly-review/latest') {
      body = {
        'week_start': '2026-12-14',
        'message': 'Two of three highlights landed.',
        'cards': [
          {'type': 'scorecard'},
          {'type': 'pattern'},
        ],
      };
    } else if (path == '/api/v1/ai/weekly-review/run') {
      body = {
        'status': 'completed',
        'review': {
          'week_start': '2026-12-14',
          'message': 'Two of three highlights landed.',
          'cards': [
            {'type': 'scorecard'},
            {'type': 'pattern'},
          ],
        },
      };
    } else if (path == '/api/v1/knowledge/items') {
      body = [
        {'title': 'The Effective Executive', 'item_type': 'book'},
      ];
    } else if (path == '/api/v1/memory-anchors') {
      body = {
        'from': '2026-12-11',
        'to': '2026-12-17',
        'range': 'week',
        'slots': [
          {
            'date': '2026-12-17',
            'anchor': {
              'id': 'anchor-1',
              'date': '2026-12-17',
              'sentence': 'User prefers focused mornings before 10:00',
              'updated_at': '2026-12-17T22:00:00Z',
              'version': 1,
            },
          },
          {'date': '2026-12-16', 'anchor': null},
        ],
      };
    } else if (path == '/api/v1/connectors/external-tasks') {
      body = {
        'tasks': [
          {
            'title': 'Ship Shelvo Auth',
            'workspace_tag': 'Work',
            'status': 'in_progress',
          },
        ],
      };
    } else {
      status = 404;
      body = {'detail': 'not found'};
    }
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await request.response.close();
  });
  return server;
}

void main() {
  test(
    'gateway parses day telemetry, anchors, inspector and review run',
    () async {
      final paths = <String>[];
      final server = await _startServer(onPath: paths.add);
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
      final gateway = WarRoomGateway(dio);

      final day = await gateway.fetchDay(_today);
      expect(day.deepWorkSec, 5400);
      expect(day.workMaintenanceSec, 1800);
      expect(day.driftSec, 1200);
      expect(day.trackedSec, 8400);
      expect(day.highlight?.title, 'Ship Shelvo Auth');
      expect(day.prayers.map((prayer) => prayer.name), ['fajr', 'dhuhr']);
      expect(day.hasActual, isTrue);
      expect(day.hasPlanned, isTrue);
      expect(day.isEmpty, isFalse);

      final week = await gateway.fetchWeek(_today);
      expect(week, hasLength(7));
      expect(formatWarRoomDateKey(week.first.date), '2026-12-11');
      expect(formatWarRoomDateKey(week.last.date), '2026-12-17');

      final inspector = await gateway.fetchInspector();
      expect(inspector.briefingMessage, 'Protect the checkout flow block.');
      expect(inspector.latestReview?.weekStart, '2026-12-14');
      expect(inspector.latestReview?.cardCount, 2);
      expect(inspector.linkedNotes, hasLength(2));
      expect(
        inspector.linkedNotes.map((note) => note.source),
        containsAll(<String>['knowledge', 'memory']),
      );
      expect(inspector.clickupTasks.single.workspaceTag, 'Work');

      await gateway.runWeeklyReview();
      expect(
        paths,
        contains('GET /api/v1/telemetry/sessions/summary?date=2026-12-17'),
      );
      expect(
        paths,
        contains(
          'GET /api/v1/spiritual/prayer-logs?from=2026-12-17&to=2026-12-17',
        ),
      );
      expect(paths, contains('POST /api/v1/ai/weekly-review/run?'));

      await server.close(force: true);
    },
  );

  test(
    'repository serves the cached snapshot offline and errors without cache',
    () async {
      final server = await _startServer();
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
      final gateway = WarRoomGateway(dio);
      final repository = WarRoomRepository(gateway, clock: () => _today);

      final online = await repository.loadDashboard();
      expect(online.offline, isFalse);
      // The week's last row is today and reused as the day (no duplicate call).
      expect(identical(online.day, online.week.last), isTrue);
      expect(online.inspector.latestReview?.weekStart, '2026-12-14');

      await server.close(force: true);
      final offline = await repository.loadDashboard();
      expect(offline.offline, isTrue);
      expect(offline.day.highlight?.title, 'Ship Shelvo Auth');
      expect(offline.inspector.clickupTasks, hasLength(1));

      final cold = WarRoomRepository(gateway, clock: () => _today);
      await expectLater(cold.loadDashboard(), throwsA(isA<GatewayNetwork>()));
    },
  );

  test(
    'repository runs the weekly review and refreshes the inspector',
    () async {
      final server = await _startServer();
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
      final repository = WarRoomRepository(
        WarRoomGateway(dio),
        clock: () => _today,
      );
      await repository.loadDashboard();
      final inspector = await repository.runWeeklyReview();
      expect(inspector.latestReview?.cardCount, 2);
      await server.close(force: true);
    },
  );

  test('empty day payload stays empty', () {
    final day = WarRoomDay.fromSummaryJson(
      const {'date': '2026-12-17'},
      fallbackDate: _today,
    );
    expect(day.isEmpty, isTrue);
    expect(day.focusShare, 0);
    expect(day.anchorCount, 0);
  });

  test(
    'empty sources are a valid empty dashboard, never a network error',
    () async {
      final server = await _startEmptyServer();
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}'));
      final gateway = WarRoomGateway(dio);
      final inspector = await gateway.fetchInspector();
      expect(inspector.isEmpty, isTrue);
      final repository = WarRoomRepository(gateway, clock: () => _today);
      final snapshot = await repository.loadDashboard();
      expect(snapshot.offline, isFalse);
      expect(snapshot.week.every((day) => day.isEmpty), isTrue);
      expect(snapshot.inspector.isEmpty, isTrue);
      await server.close(force: true);
    },
  );
}

Future<HttpServer> _startEmptyServer() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    final path = request.uri.path;
    Object? body = const <String, Object?>{};
    var status = 200;
    if (path == '/api/v1/telemetry/sessions/summary') {
      body = {
        'date': request.uri.queryParameters['date'] ?? '2026-12-17',
        'deep_work_sec': 0,
        'work_maintenance_sec': 0,
        'drift_sec': 0,
        'other_sec': 0,
        'total_sec': 0,
        'laser': null,
        'highlight': null,
      };
    } else if (path == '/api/v1/spiritual/prayer-logs') {
      body = <Object>[];
    } else if (path == '/api/v1/ai/briefing' ||
        path == '/api/v1/ai/weekly-review/latest') {
      status = 404;
      body = {'detail': 'not found'};
    } else if (path == '/api/v1/knowledge/items') {
      body = <Object>[];
    } else if (path == '/api/v1/memory-anchors') {
      body = {
        'from': '2026-12-11',
        'to': '2026-12-17',
        'range': 'week',
        'slots': <Object>[],
      };
    } else if (path == '/api/v1/connectors/external-tasks') {
      body = {'tasks': <Object>[]};
    }
    request.response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await request.response.close();
  });
  return server;
}
