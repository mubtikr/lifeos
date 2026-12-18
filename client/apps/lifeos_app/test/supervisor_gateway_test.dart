import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/today/data/supervisor_gateway.dart';

/// Captures every request so the tests assert paths, headers and parsing
/// without a network.
class _CaptureAdapter implements HttpClientAdapter {
  _CaptureAdapter(this.responder);

  final ResponseBody Function(RequestOptions options) responder;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return responder(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object? body, {int status = 200}) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, Object?> _proposalJson({
  String id = 'proposal-1',
  String title = 'Schedule Car Oil Change & Inspection',
  String status = 'pending',
  String start = '2026-12-17T14:15:00Z',
  String end = '2026-12-17T15:15:00Z',
}) => {
  'id': id,
  'source_module': 'finance',
  'title': title,
  'cognitive_profile': 'physical_errand',
  'proposed_start': start,
  'proposed_end': end,
  'rationale': 'Post-Asr free gap · low cognitive energy needed.',
  'status': status,
  'candidates': <Object?>[],
  'created_at': '2026-12-16T14:00:00Z',
};

Dio _dio(_CaptureAdapter adapter) =>
    Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))..httpClientAdapter = adapter;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('listPending asks for pending proposals and sorts by start', () async {
    final adapter = _CaptureAdapter(
      (_) => _json({
        'proposals': [
          _proposalJson(
            id: 'late',
            title: 'Late slot',
            start: '2026-12-18T09:00:00Z',
            end: '2026-12-18T10:00:00Z',
          ),
          _proposalJson(),
          _proposalJson(
            id: 'already-approved',
            title: 'Already approved',
            status: 'approved',
          ),
        ],
      }),
    );
    final pending = await DioSupervisorGateway(_dio(adapter)).listPending();
    expect(pending.map((p) => p.id).toList(), ['proposal-1', 'late']);
    expect(pending.every((p) => p.isPending), isTrue);
    expect(
      pending.first.rationale,
      'Post-Asr free gap · low cognitive energy needed.',
    );
    expect(pending.first.cognitiveProfile, 'physical_errand');
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/api/v1/calendar/proposals');
    expect(request.queryParameters, {'status': 'pending'});
  });

  test(
    'approve sends the deterministic Idempotency-Key and maps the event',
    () async {
      final adapter = _CaptureAdapter(
        (_) => _json({
          'proposal': _proposalJson(
            status: 'approved',
          )..['lifeos_event_id'] = 'lifeos:abc',
          'event': {
            'all_day': false,
            'calendar_id': 'primary',
            'end': '2026-12-17T15:15:00Z',
            'is_owned': true,
            'lifeos_event_id': 'lifeos:abc',
            'notes': 'LifeOS',
            'provider_event_id': 'evt-1',
            'start': '2026-12-17T14:15:00Z',
            'title': 'Schedule Car Oil Change & Inspection',
          },
        }),
      );
      final outcome = await DioSupervisorGateway(
        _dio(adapter),
      ).approve('proposal-1');
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/api/v1/calendar/proposals/proposal-1/approve');
      expect(
        request.headers['Idempotency-Key'],
        'supervisor-approve-proposal-1',
      );
      expect(outcome.proposal.status, 'approved');
      expect(outcome.proposal.lifeosEventId, 'lifeos:abc');
      expect(outcome.event?.lifeosEventId, 'lifeos:abc');
      expect(outcome.event?.title, 'Schedule Car Oil Change & Inspection');
      expect(outcome.event?.calendarId, 'primary');
    },
  );

  test('shift posts and returns the new pending proposal', () async {
    final adapter = _CaptureAdapter(
      (_) => _json({
        'candidates': <Object?>[],
        'previous_proposal_id': 'proposal-1',
        'previous_status': 'shifted',
        'proposal': _proposalJson(
          id: 'proposal-shifted',
          start: '2026-12-18T14:15:00Z',
          end: '2026-12-18T15:15:00Z',
        ),
      }),
    );
    final shifted = await DioSupervisorGateway(
      _dio(adapter),
    ).shift('proposal-1');
    expect(
      adapter.requests.single.path,
      '/api/v1/calendar/proposals/proposal-1/shift',
    );
    expect(shifted.id, 'proposal-shifted');
    expect(shifted.status, 'pending');
    expect(shifted.proposedStart.toUtc(), DateTime.utc(2026, 12, 18, 14, 15));
  });

  test('dismiss posts and returns the dismissed proposal', () async {
    final adapter = _CaptureAdapter(
      (_) => _json(_proposalJson(status: 'dismissed')),
    );
    final dismissed = await DioSupervisorGateway(
      _dio(adapter),
    ).dismiss('proposal-1');
    expect(
      adapter.requests.single.path,
      '/api/v1/calendar/proposals/proposal-1/dismiss',
    );
    expect(dismissed.status, 'dismissed');
  });

  test('rebalance sends the optional date and maps the shift plan', () async {
    final moved = _proposalJson(
      id: 'proposal-moved',
      start: '2026-12-18T14:15:00Z',
      end: '2026-12-18T15:15:00Z',
    );
    final adapter = _CaptureAdapter(
      (_) => _json({
        'triggered': true,
        'reason': 'An urgent meeting collided with your slot.',
        'shifts': [
          {'previous_proposal_id': 'proposal-1', 'proposal': moved},
        ],
      }),
    );
    final plan = await DioSupervisorGateway(
      _dio(adapter),
    ).rebalance(date: DateTime(2026, 12, 17));
    final request = adapter.requests.single;
    expect(request.path, '/api/v1/calendar/rebalance');
    expect(request.data, {'date': '2026-12-17'});
    expect(plan.triggered, isTrue);
    expect(plan.reason, 'An urgent meeting collided with your slot.');
    expect(plan.shifts.single.previousProposalId, 'proposal-1');
    expect(plan.shifts.single.proposal.id, 'proposal-moved');
  });

  test('an RFC 7807 error response maps to the server failure kind', () async {
    final adapter = _CaptureAdapter(
      (_) => _json({
        'type': 'about:blank',
        'title': 'Conflict',
        'status': 409,
        'detail': 'proposal is not pending',
        'instance': '/api/v1/calendar/proposals/proposal-1/approve',
        'code': 'proposal_not_pending',
      }, status: 409),
    );
    await expectLater(
      DioSupervisorGateway(_dio(adapter)).approve('proposal-1'),
      throwsA(
        isA<SupervisorFailure>().having(
          (failure) => failure.kind,
          'kind',
          SupervisorFailureKind.server,
        ),
      ),
    );
  });

  test('a transport failure maps to the offline failure kind', () async {
    final dio = Dio(BaseOptions(baseUrl: lifeosApiBaseUrl))
      ..httpClientAdapter = _OfflineAdapter();
    await expectLater(
      DioSupervisorGateway(dio).listPending(),
      throwsA(
        isA<SupervisorFailure>().having(
          (failure) => failure.kind,
          'kind',
          SupervisorFailureKind.offline,
        ),
      ),
    );
  });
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
