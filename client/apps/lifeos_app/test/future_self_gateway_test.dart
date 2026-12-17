import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';

/// Captures every request so the tests assert paths, payloads and parsing
/// without a network.
class _CaptureAdapter implements HttpClientAdapter {
  _CaptureAdapter(this.responses);

  final Map<String, String> responses;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = responses[options.path] ?? '{}';
    return ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'fetchSnapshot combines the profile and goals contract endpoints',
    () async {
      final adapter = _CaptureAdapter({
        '/api/v1/identity/profile': jsonEncode({
          'id': 'user-1',
          'anti_vision_narrative': 'A scattered year.',
          'vision_3yr': {'business': 'Build a calm company'},
          'identity_statements': ['I ship daily'],
          'reality_audit': <String, Object?>{},
          'updated_at': '2026-12-17T00:00:00Z',
        }),
        '/api/v1/identity/goals': jsonEncode([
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
        ]),
      });
      final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
        ..httpClientAdapter = adapter;
      final snapshot = await DioFutureSelfGateway(dio).fetchSnapshot();
      expect(snapshot.antiVision, 'A scattered year.');
      expect(snapshot.visionStatements, ['Build a calm company']);
      expect(snapshot.goals, hasLength(1));
      expect(snapshot.goals.single.title, 'Ship System 2');
      expect(snapshot.goals.single.hasMetric, isTrue);
      expect(snapshot.goals.single.metricLabel, '35 / 100');
      expect(snapshot.isEmpty, isFalse);
      expect(
        adapter.requests.map((request) => request.path).toList(),
        ['/api/v1/identity/profile', '/api/v1/identity/goals'],
      );
    },
  );

  test(
    'a 404 identity profile maps to an empty snapshot, not an error',
    () async {
      final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
        ..httpClientAdapter = _NotFoundProfileAdapter();
      final snapshot = await DioFutureSelfGateway(dio).fetchSnapshot();
      expect(snapshot.isEmpty, isTrue);
      expect(snapshot.antiVision, isEmpty);
      expect(snapshot.goals, isEmpty);
    },
  );

  test(
    'sendCoachMessage posts the prompt and parses structured cards',
    () async {
      final adapter = _CaptureAdapter({
        '/api/v1/ai/coach/messages': jsonEncode({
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
            {'kind': 'future_card_kind'},
          ],
        }),
      });
      final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
        ..httpClientAdapter = adapter;
      final reply = await DioFutureSelfGateway(
        dio,
      ).sendCoachMessage('How was my week?');
      expect(reply.role, CoachRole.coach);
      expect(reply.text, 'Here is your weekly review.');
      expect(reply.cards, hasLength(3));
      expect(reply.cards[0], isA<WeeklyScorecardCardView>());
      final scorecard = reply.cards[0] as WeeklyScorecardCardView;
      expect(scorecard.memoryStripDays, 7);
      expect(scorecard.pillarMomentum.single.momentum, 72.5);
      expect(reply.cards[1], isA<McpApprovalCardView>());
      expect((reply.cards[1] as McpApprovalCardView).arguments, {
        'result': 'win',
      });
      expect(reply.cards[2], isA<UnknownCoachCardView>());
      final captured = adapter.requests.single;
      expect(captured.method, 'POST');
      expect(captured.path, '/api/v1/ai/coach/messages');
      expect(captured.data, {'message': 'How was my week?'});
    },
  );

  test('transport failures map to the offline failure kind', () async {
    final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
      ..httpClientAdapter = _OfflineAdapter();
    await expectLater(
      DioFutureSelfGateway(dio).sendCoachMessage('hello'),
      throwsA(
        isA<FutureSelfFailure>().having(
          (failure) => failure.kind,
          'kind',
          FutureSelfFailureKind.offline,
        ),
      ),
    );
  });
}

class _NotFoundProfileAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/api/v1/identity/profile') {
      return ResponseBody.fromString(
        jsonEncode({
          'type': 'about:blank',
          'title': 'Not Found',
          'status': 404,
          'detail': 'identity profile not found',
          'instance': '/api/v1/identity/profile',
          'code': 'identity_not_found',
        }),
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString(
      '[]',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'no network',
    );
  }

  @override
  void close({bool force = false}) {}
}
