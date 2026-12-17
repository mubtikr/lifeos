/// Future Self Coach API gateway over the authenticated Dio transport
/// (TASK-404, Doc 07 §6.4).
///
/// Mirrors the app's established gateway pattern (`DioMemoryGateway`): the
/// JWT-bearing Dio carries the session and rotates on 401 while generated
/// `api_client` DTOs own the wire deserialization (never hand-edited — Doc 07
/// §1.10). Every transport error AND every decode/mapping failure is converted
/// to a [FutureSelfFailure] inside `_guard` (Doc 01 §8-9).
library;

import 'package:api_client/api.dart';
import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'future_self_gateway.g.dart';

/// Broad failure class used to pick the calm offline vs error face.
enum FutureSelfFailureKind {
  /// The device could not reach the API (no network / timeout).
  offline,

  /// The API rejected the call or returned an unusable body.
  server,

  /// Anything else (decoding, unexpected transport shape).
  unexpected,
}

/// A calm-message failure raised for every transport/contract problem.
///
/// The UI renders its own localized error copy (Doc 01 §8-9.5: never raw
/// stack traces or HTTP codes); this type carries diagnostic detail only.
class FutureSelfFailure implements Exception {
  /// Creates a failure.
  const FutureSelfFailure(
    this.detail, {
    this.kind = FutureSelfFailureKind.server,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs unexpected classification.
  final FutureSelfFailureKind kind;

  @override
  String toString() => 'FutureSelfFailure($detail)';
}

/// The Future Self endpoints the feature consumes.
abstract interface class FutureSelfGateway {
  /// `GET /api/v1/identity/profile` + `GET /api/v1/identity/goals` snapshot.
  Future<FutureSelfSnapshot> fetchSnapshot();

  /// `POST /api/v1/ai/coach/messages` — one interactive coach turn.
  Future<CoachMessageView> sendCoachMessage(String message);
}

/// Dio-backed implementation of [FutureSelfGateway].
class DioFutureSelfGateway implements FutureSelfGateway {
  /// Creates the gateway over the authenticated Dio.
  const DioFutureSelfGateway(this._dio);

  final Dio _dio;

  @override
  Future<FutureSelfSnapshot> fetchSnapshot() => _guard(() async {
    // A brand-new account has no identity profile yet: the API answers 404
    // `identity_not_found`, which means "empty", not "error" (Doc 01 §8-9.3).
    ProfileDto? profile;
    try {
      final profileResponse = await _dio.get<Object>(
        '/api/v1/identity/profile',
      );
      profile = ProfileDto.fromJson(_asMap(profileResponse.data));
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;
    }
    final goalsResponse = await _dio.get<Object>('/api/v1/identity/goals');
    final goals = GoalDto.listFromJson(goalsResponse.data);
    return FutureSelfSnapshot(
      antiVision: profile?.antiVisionNarrative ?? '',
      visionStatements: _visionStatements(profile?.vision3yr),
      goals: [
        for (final goal in goals)
          GoalNode(
            id: goal.id,
            title: goal.title,
            pillarKey: goal.pillarKey,
            hierarchyLevel: goal.hierarchyLevel,
            parentId: goal.parentId,
            metricCurrent: goal.metricCurrent,
            metricTarget: goal.metricTarget,
          ),
      ],
    );
  });

  @override
  Future<CoachMessageView> sendCoachMessage(String message) => _guard(() async {
    final response = await _dio.post<Object>(
      '/api/v1/ai/coach/messages',
      data: {'message': message},
    );
    final dto = CoachMessageDto.fromJson(_asMap(response.data));
    if (dto == null) {
      throw const FutureSelfFailure('expected a coach message body');
    }
    return CoachMessageView(
      id: 'coach-${DateTime.now().microsecondsSinceEpoch}',
      role: CoachRole.coach,
      text: dto.message,
      cards: [for (final card in dto.cards) _cardFromDto(card)],
    );
  });

  CoachCardView _cardFromDto(CoachCardDto dto) => switch (dto.kind) {
    'acquisition_roi' => AcquisitionRoiCardView(
      freeOption: dto.freeOption ?? '',
      paidOption: dto.paidOption ?? '',
      budgetCheck: dto.budgetCheck ?? '',
    ),
    'weekly_scorecard' => WeeklyScorecardCardView(
      headline: dto.headline ?? '',
      pillarMomentum: [
        for (final line in dto.pillarMomentum ?? const <PillarMomentumDto>[])
          PillarMomentumView(pillar: line.pillar, momentum: line.momentum),
      ],
      memoryStripDays: dto.memoryStripDays ?? 0,
    ),
    'supervisor_proposal' => SupervisorProposalCardView(
      title: dto.title ?? '',
      summary: dto.summary ?? '',
    ),
    'mcp_approval' => McpApprovalCardView(
      server: dto.server ?? '',
      tool: dto.tool ?? '',
      arguments: _argumentsMap(dto.arguments),
      readOnly: dto.readOnly ?? false,
    ),
    _ => UnknownCoachCardView(kind: dto.kind),
  };

  Map<String, Object?> _argumentsMap(Object? value) {
    if (value is Map) return value.cast<String, Object?>();
    return const {};
  }

  List<String> _visionStatements(Object? vision) {
    if (vision is String) {
      return vision.trim().isEmpty ? const [] : [vision.trim()];
    }
    if (vision is List) {
      return [
        for (final item in vision)
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ];
    }
    if (vision is Map) {
      final statements = <String>[];
      for (final value in vision.values) {
        if (value is String && value.trim().isNotEmpty) {
          statements.add(value.trim());
        } else if (value is Map && value['text'] is String) {
          final text = (value['text'] as String).trim();
          if (text.isNotEmpty) statements.add(text);
        }
      }
      return statements;
    }
    return const [];
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on FutureSelfFailure {
      rethrow;
    } on DioException catch (error) {
      final kind = switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => FutureSelfFailureKind.offline,
        DioExceptionType.badResponse ||
        DioExceptionType.badCertificate ||
        DioExceptionType.cancel ||
        DioExceptionType.transformTimeout => FutureSelfFailureKind.server,
        DioExceptionType.unknown => FutureSelfFailureKind.offline,
      };
      throw FutureSelfFailure(
        '${error.type.name}: ${error.message ?? ''}',
        kind: kind,
      );
    } on Object catch (error) {
      throw FutureSelfFailure(
        'unexpected: $error',
        kind: FutureSelfFailureKind.unexpected,
      );
    }
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    throw const FutureSelfFailure('expected a JSON object body');
  }
}

/// Application-wide Future Self gateway.
@Riverpod(keepAlive: true)
FutureSelfGateway futureSelfGateway(Ref ref) {
  ref.watch(authSessionProvider);
  return DioFutureSelfGateway(ref.watch(dioProvider));
}
