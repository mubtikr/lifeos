/// AI Calendar Supervisor proposal gateway over the authenticated Dio
/// transport (TASK-502; Doc 02 §2.4, Doc 07 §3.1).
///
/// Mirrors the app's established gateway pattern (`DioFutureSelfGateway`,
/// `DioHorizonGateway`): the JWT-bearing Dio carries the session and rotates
/// on 401 while generated `api_client` DTOs own wire deserialization
/// (Doc 07 §1.10 — never hand-edited). Every transport error and every
/// decode failure folds into a sealed [SupervisorFailure] inside `_guard`
/// (Doc 01 §8-9: the UI renders its own calm copy, never raw codes).
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/today/domain/supervisor_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'supervisor_gateway.g.dart';

/// Broad failure classes used to pick the offline vs error face.
enum SupervisorFailureKind {
  /// The device could not reach the API (no network / timeout).
  offline,

  /// The API rejected the call or returned an unusable status.
  server,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// A calm-message failure raised for every transport/contract problem.
class SupervisorFailure implements Exception {
  /// Creates a failure.
  const SupervisorFailure(
    this.detail, {
    this.kind = SupervisorFailureKind.server,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs unexpected classification.
  final SupervisorFailureKind kind;

  @override
  String toString() => 'SupervisorFailure($detail)';
}

/// Deterministic approve idempotency key for [proposalId].
///
/// Doc 07 §3.1-3 makes `Idempotency-Key` mandatory on mutating POSTs, and the
/// backend also derives a deterministic `lifeos:<uuid>` event id from the
/// proposal (`LifeOsEventId::from_proposal`) — the deterministic key means a
/// timeout-retry can never double-write.
String supervisorApproveIdempotencyKey(String proposalId) =>
    'supervisor-approve-$proposalId';

/// The Supervisor endpoints this feature consumes.
abstract interface class SupervisorGateway {
  /// `GET /api/v1/calendar/proposals?status=pending` — pending proposals in
  /// proposed-start order.
  Future<List<SupervisorProposalView>> listPending();

  /// `POST /api/v1/calendar/proposals/{id}/approve` — idempotent write
  /// (requires the `Idempotency-Key` header).
  Future<ApproveProposalOutcome> approve(String proposalId);

  /// `POST /api/v1/calendar/proposals/{id}/shift` — moves the proposal to
  /// the next optimal slot and returns the new pending proposal.
  Future<SupervisorProposalView> shift(String proposalId);

  /// `POST /api/v1/calendar/proposals/{id}/dismiss` — closes the proposal.
  Future<SupervisorProposalView> dismiss(String proposalId);

  /// `POST /api/v1/calendar/rebalance` — Level 3 Day Rebalance plan.
  Future<RebalancePlanView> rebalance({DateTime? date});
}

/// Dio-backed implementation of [SupervisorGateway].
class DioSupervisorGateway implements SupervisorGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioSupervisorGateway(this._dio);

  final Dio _dio;

  static const _base = '/api/v1';

  @override
  Future<List<SupervisorProposalView>> listPending() => _guard(() async {
    final response = await _dio.get<Object>(
      '$_base/calendar/proposals',
      queryParameters: {'status': 'pending'},
    );
    final parsed = ProposalListResponse.fromJson(response.data);
    if (parsed == null) {
      throw const FormatException('expected a proposal list body');
    }
    final pending = [
      for (final dto in parsed.proposals)
        if (dto.status == 'pending') _proposal(dto),
    ];
    return sortSupervisorProposals(pending);
  });

  @override
  Future<ApproveProposalOutcome> approve(String proposalId) => _guard(() async {
    final response = await _dio.post<Object>(
      '$_base/calendar/proposals/$proposalId/approve',
      options: Options(
        headers: {
          'Idempotency-Key': supervisorApproveIdempotencyKey(proposalId),
        },
      ),
    );
    final parsed = ApproveProposalResponse.fromJson(response.data);
    if (parsed == null) {
      throw const FormatException('expected an approve response body');
    }
    final event = parsed.event;
    return ApproveProposalOutcome(
      proposal: _proposal(parsed.proposal),
      event: ApprovedCalendarEventView(
        title: event.title,
        start: event.start.toUtc(),
        end: event.end.toUtc(),
        lifeosEventId: event.lifeosEventId,
        calendarId: event.calendarId,
        notes: event.notes,
      ),
    );
  });

  @override
  Future<SupervisorProposalView> shift(String proposalId) => _guard(() async {
    final response = await _dio.post<Object>(
      '$_base/calendar/proposals/$proposalId/shift',
    );
    final parsed = ShiftProposalResponse.fromJson(response.data);
    if (parsed == null) {
      throw const FormatException('expected a shift response body');
    }
    return _proposal(parsed.proposal);
  });

  @override
  Future<SupervisorProposalView> dismiss(String proposalId) => _guard(() async {
    final response = await _dio.post<Object>(
      '$_base/calendar/proposals/$proposalId/dismiss',
    );
    final parsed = ProposalDto.fromJson(response.data);
    if (parsed == null) {
      throw const FormatException('expected a proposal body');
    }
    return _proposal(parsed);
  });

  @override
  Future<RebalancePlanView> rebalance({DateTime? date}) => _guard(() async {
    final response = await _dio.post<Object>(
      '$_base/calendar/rebalance',
      data: {if (date != null) 'date': _dateKey(date)},
    );
    final parsed = RebalanceResponse.fromJson(response.data);
    if (parsed == null) {
      throw const FormatException('expected a rebalance response body');
    }
    return RebalancePlanView(
      triggered: parsed.triggered,
      reason: parsed.reason,
      shifts: [
        for (final shift in parsed.shifts)
          RebalanceShiftView(
            previousProposalId: shift.previousProposalId,
            proposal: _proposal(shift.proposal),
          ),
      ],
    );
  });

  SupervisorProposalView _proposal(ProposalDto dto) => SupervisorProposalView(
    id: dto.id,
    title: dto.title,
    sourceModule: dto.sourceModule,
    status: dto.status,
    proposedStart: dto.proposedStart.toUtc(),
    proposedEnd: dto.proposedEnd.toUtc(),
    rationale: dto.rationale,
    cognitiveProfile: dto.cognitiveProfile,
    lifeosEventId: dto.lifeosEventId,
  );

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == null) {
        throw SupervisorFailure(
          'transport: ${error.type}',
          kind: SupervisorFailureKind.offline,
        );
      }
      throw SupervisorFailure('status $status');
    } on SupervisorFailure {
      rethrow;
    } on Object catch (error) {
      throw SupervisorFailure(
        'unexpected: $error',
        kind: SupervisorFailureKind.unexpected,
      );
    }
  }

  static String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

/// The gateway bound to the signed-in account.
@Riverpod(keepAlive: true)
SupervisorGateway supervisorGateway(Ref ref) =>
    DioSupervisorGateway(ref.watch(dioProvider));
