import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/health_habits/data/health_habits_gateway.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';

/// Records requests and serves canned JSON responses through Dio's adapter.
class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int statusCode = 200;
  Object? payload;
  DioExceptionType? throwType;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final failure = throwType;
    if (failure != null) {
      throw DioException(requestOptions: options, type: failure);
    }
    return ResponseBody.fromString(
      jsonEncode(payload),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeAdapter adapter;
  late Dio dio;
  late DioHealthHabitsGateway gateway;

  setUp(() {
    adapter = _FakeAdapter();
    dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = adapter;
    gateway = DioHealthHabitsGateway(dio);
  });

  final habitJson = {
    'id': 'habit-1',
    'pillar_id': 'pillar-health',
    'title': 'Read 1 page',
    'active': true,
    'archived': false,
    'anchor_event': 'Fajr',
    'seed_action': 'read 1 physical page',
    'target_action': 'read 20 pages',
    'stage': 'seed',
    'momentum_score': '81.73',
    'today': {'date': '2026-12-16'},
    'progression': {
      'consecutive_misses': 0,
      'consistency_14d_pct': '85.71',
      'continuous_target_days': 0,
      'next_stage': 'sprout',
      'sprout_volume_increase_min_pct': 25,
      'sprout_volume_increase_max_pct': 50,
    },
    'unlock_explanation': {
      'active_building': 2,
      'blocking': <Object?>[],
      'code': 'incubator_capacity_cap',
      'continuous_target_days': 0,
      'criteria': 'Unlock when both habits pass 80% stability',
      'stability_threshold_pct': 80,
    },
  };

  final conditionJson = {
    'id': 'cond-1',
    'condition_name': 'Patellofemoral knee syndrome',
    'category': 'chronic',
    'severity': 'recovering',
    'safety_constraints': ['no_high_impact_running'],
    'active': true,
  };

  final ruleJson = {
    'key': 'no_high_impact_running',
    'condition_id': 'cond-1',
    'condition_name': 'Patellofemoral knee syndrome',
    'severity': 'recovering',
  };

  test('listHabits GETs /api/v1/habits with as_of and maps DTOs', () async {
    adapter.payload = [habitJson];
    final habits = await gateway.listHabits(asOf: '2026-12-16');
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/api/v1/habits');
    expect(request.queryParameters['as_of'], '2026-12-16');
    expect(habits.single.id, 'habit-1');
    expect(habits.single.stage, HabitStage.seed);
    expect(habits.single.unlockExplanation?.stabilityThresholdPct, 80);
  });

  test('createHabit POSTs the BJ Fogg fields to /api/v1/habits', () async {
    adapter.payload = habitJson;
    final created = await gateway.createHabit(
      title: 'Read 1 page',
      pillarId: 'pillar-health',
      anchorEvent: 'Fajr',
      seedAction: 'read 1 physical page',
      targetAction: 'read 20 pages',
    );
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/habits');
    final data = request.data! as Map<String, Object?>;
    expect(data['title'], 'Read 1 page');
    expect(data['pillar_id'], 'pillar-health');
    expect(data['anchor_event'], 'Fajr');
    expect(data['seed_action'], 'read 1 physical page');
    expect(data['target_action'], 'read 20 pages');
    expect(created.stage, HabitStage.seed);
  });

  test(
    'logHabit POSTs the log with client_event_id to the habit route',
    () async {
      adapter.payload = habitJson;
      await gateway.logHabit(
        habitId: 'habit-1',
        date: '2026-12-16',
        status: 'done',
        clientEventId: 'hci-abc',
        asOf: '2026-12-16',
      );
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/habits/habit-1/logs');
      expect(request.queryParameters['as_of'], '2026-12-16');
      expect(request.data, {
        'client_event_id': 'hci-abc',
        'date': '2026-12-16',
        'status': 'done',
      });
    },
  );

  test('activateHabit POSTs /api/v1/habits/{id}/activate', () async {
    adapter.payload = habitJson;
    final habit = await gateway.activateHabit('habit-1');
    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/api/v1/habits/habit-1/activate');
    expect(habit.id, 'habit-1');
  });

  test('conditions CRUD maps DTOs and contraindications', () async {
    adapter.payload = [conditionJson];
    final conditions = await gateway.listConditions();
    expect(conditions.single.safetyConstraints, ['no_high_impact_running']);
    expect(adapter.requests.last.path, '/api/v1/health/conditions');

    adapter.payload = conditionJson;
    final created = await gateway.createCondition(
      conditionName: 'Patellofemoral knee syndrome',
      category: 'chronic',
      severity: 'recovering',
      safetyConstraints: const ['no_high_impact_running'],
    );
    expect(adapter.requests.last.method, 'POST');
    expect(created.id, 'cond-1');

    final updated = await gateway.updateCondition(
      'cond-1',
      conditionName: 'Updated condition',
      active: false,
    );
    expect(adapter.requests.last.method, 'PATCH');
    expect(adapter.requests.last.path, '/api/v1/health/conditions/cond-1');
    expect(adapter.requests.last.data, {
      'condition_name': 'Updated condition',
      'active': false,
    });
    expect(updated.id, 'cond-1');

    // A toggle-only PATCH must never send safety_constraints (would clear it).
    await gateway.updateCondition('cond-1', active: true);
    expect(adapter.requests.last.data, {'active': true});

    adapter
      ..statusCode = 204
      ..payload = null;
    await gateway.deleteCondition('cond-1');
    expect(adapter.requests.last.method, 'DELETE');

    adapter
      ..statusCode = 200
      ..payload = [ruleJson];
    final rules = await gateway.contraindications();
    expect(rules.single.key, 'no_high_impact_running');
    expect(
      adapter.requests.last.path,
      '/api/v1/health/conditions/contraindications',
    );
  });

  test('listPillars GETs /api/v1/identity/pillars', () async {
    adapter.payload = [
      {
        'id': 'pillar-health',
        'pillar_key': 'health',
        'weekly_floor_hours': '3.00',
      },
    ];
    final pillars = await gateway.listPillars();
    expect(adapter.requests.single.path, '/api/v1/identity/pillars');
    expect(pillars.single.id, 'pillar-health');
    expect(pillars.single.pillarKey, 'health');
  });

  test(
    'classifies connection failures as offline and bad responses as server',
    () async {
      adapter.throwType = DioExceptionType.connectionError;
      await expectLater(
        gateway.listHabits(),
        throwsA(
          isA<HealthFailure>().having(
            (f) => f.kind,
            'kind',
            HealthFailureKind.offline,
          ),
        ),
      );
      adapter.throwType = DioExceptionType.badResponse;
      await expectLater(
        gateway.listHabits(),
        throwsA(
          isA<HealthFailure>().having(
            (f) => f.kind,
            'kind',
            HealthFailureKind.server,
          ),
        ),
      );
    },
  );
}
