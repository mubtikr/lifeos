import 'dart:convert';
import 'dart:typed_data';

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/features/mcp_hub/data/mcp_hub_gateway.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  Future<ResponseBody> Function(RequestOptions options)? handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final current = handler;
    if (current == null) {
      return _jsonResponse(null);
    }
    return current(options);
  }

  @override
  void close({bool force = false}) {}

  static ResponseBody _jsonResponse(Object? payload, {int statusCode = 200}) {
    return ResponseBody.fromString(
      payload == null ? '' : jsonEncode(payload),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

Map<String, Object?> _serverJson({
  String id = 'srv-1',
  String name = 'Chess coach',
  String transport = 'streamable_http',
  bool subscriptions = false,
  bool trusted = false,
}) => {
  'id': id,
  'name': name,
  'transport': transport,
  'endpoint_or_cmd': 'https://mcp.chesscoach.app/mcp',
  'subscriptions_enabled': subscriptions,
  'trusted_local': trusted,
};

Map<String, Object?> _bindingJson() => {
  'id': 'bind-1',
  'goal_id': 'goal-1',
  'goal_title': 'Reach 1800 Elo',
  'server_id': 'srv-1',
  'metric_tool': 'get_rating',
  'jsonpath_expr': r'$.rating',
  'analysis_tools': ['get_recent_games'],
  'habit_id': 'habit-1',
  'poll_interval_min': 360,
};

void main() {
  late Dio dio;
  late _RecordingAdapter adapter;
  late DioMcpHubGateway gateway;

  setUp(() {
    dio = Dio(
      BaseOptions(
        baseUrl: 'https://api.lifeos.test',
        validateStatus: (status) => status != null && status < 400,
      ),
    );
    adapter = _RecordingAdapter();
    dio.httpClientAdapter = adapter;
    gateway = DioMcpHubGateway(dio);
  });

  test('fetchServers reads the server list and parses DTOs', () async {
    adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
      'servers': [_serverJson(), _serverJson(id: 'srv-2', name: 'Mac')],
    });
    final servers = await gateway.fetchServers();
    expect(servers, hasLength(2));
    expect(servers.first.id, 'srv-1');
    expect(servers.first.name, 'Chess coach');
    expect(servers.first.subscriptionsEnabled, isFalse);
    expect(adapter.requests.single.method, 'GET');
    expect(adapter.requests.single.path, '/api/v1/mcp/servers');
  });

  test('fetchServers tolerates a bare list and wrapper data', () async {
    adapter.handler = (_) async =>
        _RecordingAdapter._jsonResponse([_serverJson()]);
    expect(await gateway.fetchServers(), hasLength(1));

    adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
      'data': [_serverJson()],
    });
    expect(await gateway.fetchServers(), hasLength(1));
  });

  test('registerServer posts the request payload', () async {
    adapter.handler = (_) async =>
        _RecordingAdapter._jsonResponse(_serverJson(id: 'srv-new'));
    final request = RegisterServerRequest(
      name: 'Chess coach',
      transport: 'streamable_http',
      endpointOrCmd: 'https://mcp.chesscoach.app/mcp',
      subscriptionsEnabled: true,
      trustedLocal: false,
      auth: McpAuthDto(bearerToken: 'token-123'),
    );
    final server = await gateway.registerServer(request);
    expect(server.id, 'srv-new');
    final call = adapter.requests.single;
    expect(call.method, 'POST');
    expect(call.path, '/api/v1/mcp/servers');
    final body = call.data as Map<String, Object?>;
    expect(body['name'], 'Chess coach');
    expect(body['transport'], 'streamable_http');
    expect(body['endpoint_or_cmd'], 'https://mcp.chesscoach.app/mcp');
    expect(body['subscriptions_enabled'], isTrue);
    expect(body['trusted_local'], isFalse);
    final auth = body['auth']! as McpAuthDto;
    expect(auth.toJson()['bearer_token'], 'token-123');
  });

  test('updateSubscriptions patches the subscriptions flag', () async {
    adapter.handler = (_) async => _RecordingAdapter._jsonResponse(
      _serverJson(subscriptions: true),
    );
    final server = await gateway.updateSubscriptions('srv-1', true);
    expect(server.subscriptionsEnabled, isTrue);
    final call = adapter.requests.single;
    expect(call.method, 'PATCH');
    expect(call.path, '/api/v1/mcp/servers/srv-1');
    expect(call.data, {'subscriptions_enabled': true});
  });

  test('deleteServer and deleteBinding issue DELETE calls', () async {
    adapter.handler = (_) async =>
        _RecordingAdapter._jsonResponse(null, statusCode: 204);
    await gateway.deleteServer('srv-1');
    await gateway.deleteBinding('bind-1');
    expect(adapter.requests.map((request) => request.method), [
      'DELETE',
      'DELETE',
    ]);
    expect(adapter.requests.first.path, '/api/v1/mcp/servers/srv-1');
    expect(adapter.requests.last.path, '/api/v1/mcp/goal-bindings/bind-1');
  });

  test(
    'discoverTools returns the indexed count and handles empty body',
    () async {
      adapter.handler = (_) async =>
          _RecordingAdapter._jsonResponse({'indexed_tools': 3});
      expect(await gateway.discoverTools('srv-1'), 3);
      expect(adapter.requests.single.method, 'POST');
      expect(
        adapter.requests.single.path,
        '/api/v1/mcp/servers/srv-1/discover',
      );

      adapter.handler = (_) async => _RecordingAdapter._jsonResponse(null);
      expect(await gateway.discoverTools('srv-1'), 0);
    },
  );

  test('fetchCachedTools parses read-only hints', () async {
    adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
      'tools': [
        {
          'name': 'get_rating',
          'description': 'Read rating',
          'input_schema': {'type': 'object'},
          'read_only_hint': true,
        },
        {
          'name': 'log_game',
          'description': 'Write game',
          'input_schema': {'type': 'object'},
          'read_only_hint': false,
        },
      ],
    });
    final tools = await gateway.fetchCachedTools('srv-1');
    expect(tools.map((tool) => tool.name), ['get_rating', 'log_game']);
    expect(tools.first.readOnlyHint, isTrue);
    expect(tools.last.readOnlyHint, isFalse);
    expect(adapter.requests.single.path, '/api/v1/mcp/servers/srv-1/tools');
  });

  test(
    'fetchBindings, createBinding and fetchGoalProgress round-trip',
    () async {
      final binding = _bindingJson();
      adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
        'bindings': [binding],
      });
      final bindings = await gateway.fetchBindings();
      expect(bindings.single.id, 'bind-1');
      expect(bindings.single.analysisTools, ['get_recent_games']);
      expect(bindings.single.pollIntervalMin, 360);

      adapter.handler = (_) async => _RecordingAdapter._jsonResponse(binding);
      final created = await gateway.createBinding(
        CreateBindingRequest(
          goalId: 'goal-1',
          serverId: 'srv-1',
          metricTool: 'get_rating',
          jsonpathExpr: r'$.rating',
          analysisTools: ['get_recent_games'],
          habitId: 'habit-1',
          pollIntervalMin: 360,
        ),
      );
      expect(created.goalId, 'goal-1');
      final createCall = adapter.requests.last;
      expect(createCall.method, 'POST');
      expect(createCall.path, '/api/v1/mcp/goal-bindings');
      final createBody = createCall.data as Map<String, Object?>;
      expect(createBody['metric_tool'], 'get_rating');
      expect(createBody['jsonpath_expr'], r'$.rating');
      expect(createBody['analysis_tools'], ['get_recent_games']);
      expect(createBody['habit_id'], 'habit-1');
      expect(createBody['poll_interval_min'], 360);

      adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
        'binding': binding,
        'server_name': 'Chess coach',
        'server_transport': 'streamable_http',
        'metric_current': '1640',
        'metric_target': '1800',
        'delta_7d': '+35',
        'days_since_last_poll': 0,
        'diagnostic': 'building',
        'snapshots': [
          {'recorded_at': '2026-12-17T09:00:00Z', 'value': '1625'},
          {'recorded_at': '2026-12-18T09:00:00Z', 'value': '1640'},
        ],
      });
      final progress = await gateway.fetchGoalProgress('bind-1');
      expect(progress.binding.id, 'bind-1');
      expect(progress.serverName, 'Chess coach');
      expect(progress.metricCurrent, '1640');
      expect(progress.delta7d, '+35');
      expect(progress.diagnostic, 'building');
      expect(progress.snapshots, hasLength(2));
      expect(progress.snapshots.last.value, '1640');
      expect(
        adapter.requests.last.path,
        '/api/v1/mcp/goal-bindings/bind-1/progress',
      );
    },
  );

  test('invokeReadTool returns the result for executed calls', () async {
    adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
      'status': 'executed',
      'result': {'rating': 1640},
    });
    final result = await gateway.invokeReadTool('srv-1', 'get_rating');
    expect(result, {'rating': 1640});
    final call = adapter.requests.single;
    expect(call.method, 'POST');
    expect(call.path, '/api/v1/mcp/servers/srv-1/invoke');
    expect(call.data, {
      'tool': 'get_rating',
      'arguments': <String, Object?>{},
    });
  });

  test('invokeReadTool rejects approval-gated responses', () async {
    adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
      'status': 'pending_approval',
      'approval_id': 'approval-1',
    });
    await expectLater(
      gateway.invokeReadTool('srv-1', 'get_rating'),
      throwsA(
        isA<McpHubFailure>()
            .having((error) => error.kind, 'kind', McpHubFailureKind.validation)
            .having((error) => error.code, 'code', 'approval_required'),
      ),
    );
  });

  test('fetchGoals and fetchHabits parse tolerant payloads', () async {
    adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
      'goals': [
        {
          'id': 'goal-1',
          'title': 'Reach 1800 Elo',
          'metric_current': '1640',
          'metric_target': '1800',
        },
      ],
    });
    final goals = await gateway.fetchGoals();
    expect(goals.single.title, 'Reach 1800 Elo');
    expect(adapter.requests.single.path, '/api/v1/identity/goals');

    adapter.handler = (_) async => _RecordingAdapter._jsonResponse({
      'habits': [
        {'id': 'habit-1', 'title': 'Daily chess puzzles'},
        {'id': 'habit-2', 'title': 'Old', 'active': false},
      ],
    });
    final habits = await gateway.fetchHabits();
    expect(habits.map((habit) => habit.id), ['habit-1']);
    expect(adapter.requests.last.path, '/api/v1/habits');
  });

  test('maps HTTP error statuses and codes', () async {
    adapter.handler = (_) async => _RecordingAdapter._jsonResponse(
      {'detail': 'missing'},
      statusCode: 404,
    );
    await expectLater(
      gateway.fetchGoalProgress('missing'),
      throwsA(
        isA<McpHubFailure>()
            .having((error) => error.kind, 'kind', McpHubFailureKind.notFound)
            .having((error) => error.statusCode, 'statusCode', 404),
      ),
    );

    adapter.handler = (_) async => _RecordingAdapter._jsonResponse(
      {'detail': 'bad request'},
      statusCode: 400,
    );
    await expectLater(
      gateway.registerServer(
        RegisterServerRequest(
          name: 'Bad',
          transport: 'streamable_http',
        ),
      ),
      throwsA(
        isA<McpHubFailure>().having(
          (error) => error.kind,
          'kind',
          McpHubFailureKind.validation,
        ),
      ),
    );

    adapter.handler = (_) async => _RecordingAdapter._jsonResponse(
      {'code': 'mcp_unavailable', 'detail': 'transport unavailable'},
      statusCode: 503,
    );
    await expectLater(
      gateway.discoverTools('srv-1'),
      throwsA(
        isA<McpHubFailure>()
            .having(
              (error) => error.kind,
              'kind',
              McpHubFailureKind.unavailable,
            )
            .having((error) => error.code, 'code', 'mcp_unavailable'),
      ),
    );

    adapter.handler = (_) async => throw DioException(
      requestOptions: RequestOptions(path: '/api/v1/mcp/servers'),
      type: DioExceptionType.connectionError,
      message: 'offline',
    );
    await expectLater(
      gateway.fetchServers(),
      throwsA(
        isA<McpHubFailure>().having(
          (error) => error.kind,
          'kind',
          McpHubFailureKind.offline,
        ),
      ),
    );
  });
}
