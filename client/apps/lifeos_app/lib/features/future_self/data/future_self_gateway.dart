/// Future Self Coach API gateway over the authenticated Dio transport
/// (TASK-404, Doc 07 §6.4; extended for T-P2-02 / T-W5-02 / T-W5-03).
///
/// Every transport error AND every decode/mapping failure is converted to a
/// [FutureSelfFailure] inside `_guard` (Doc 01 §8-9). Wire parsing is raw and
/// tolerant so the client keeps working while the T-P2-01 backend contract
/// rolls out alongside the legacy coach endpoint.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/core/auth/auth_session.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'future_self_gateway.g.dart';

/// Receive budget for one Coach turn. Completions include context assembly,
/// tool injection and System 2 generation, which routinely exceed the 10 s
/// CRUD `lifeosRequestTimeout`; keep the stream alive across the gateway wait.
const coachTurnTimeout = Duration(seconds: 120);

/// Broad failure class used to pick the right calm state in the UI.
enum FutureSelfFailureKind {
  /// The device could not reach the API (no network / timeout).
  offline,

  /// The API rejected the call or returned an unusable body.
  server,

  /// The AI service or a dependency is temporarily unavailable.
  serviceUnavailable,

  /// The AI quota is exhausted for now (HTTP 429).
  quota,

  /// The request was rejected by validation (HTTP 400/422).
  validation,

  /// The requested thread/resource no longer exists (HTTP 404).
  notFound,

  /// The request was cancelled (client stop or navigation).
  cancelled,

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
    this.statusCode,
    this.code,
    this.retryAfterSeconds,
    this.resetsAt,
  });

  /// Diagnostic detail (never rendered to the user).
  final String detail;

  /// Offline vs server vs quota vs validation classification.
  final FutureSelfFailureKind kind;

  /// HTTP status code when the failure came from a response.
  final int? statusCode;

  /// RFC 7807 / structured error code when supplied.
  final String? code;

  /// Seconds until a quota-limited request may be retried.
  final int? retryAfterSeconds;

  /// Instant when quota resets, when supplied by the server.
  final DateTime? resetsAt;

  /// True when the endpoint is simply not deployed yet (404/405/501).
  bool get isMissingEndpoint =>
      statusCode == 404 || statusCode == 405 || statusCode == 501;

  @override
  String toString() => 'FutureSelfFailure($detail)';
}

/// One `POST /api/v1/ai/coach/messages` turn request.
class CoachTurnRequest {
  /// Creates a turn request.
  const CoachTurnRequest({
    required this.message,
    this.threadId,
    this.clientMessageId,
    this.contextPillar,
  });

  /// User message text.
  final String message;

  /// Existing thread id, when continuing a conversation.
  final String? threadId;

  /// Client-generated idempotency key for the user turn.
  final String? clientMessageId;

  /// Optional active goal pillar used to scope tools/context.
  final String? contextPillar;

  /// Serializes to the wire body.
  Map<String, Object?> toJson() => {
    'message': message,
    if (threadId != null && threadId!.isNotEmpty) 'thread_id': threadId,
    if (clientMessageId != null && clientMessageId!.isNotEmpty)
      'client_message_id': clientMessageId,
    if (contextPillar != null && contextPillar!.isNotEmpty) ...{
      'context_pillar': contextPillar,
      // Legacy alias accepted by the pre-T-P2-01 endpoint.
      'goal_pillar': contextPillar,
    },
  };
}

/// Streaming events emitted by `streamCoachTurn`.
sealed class CoachStreamEvent {
  const CoachStreamEvent();
}

/// One streamed text delta.
final class CoachDeltaEvent extends CoachStreamEvent {
  /// Creates a delta event.
  const CoachDeltaEvent(this.text);

  /// Incremental assistant prose.
  final String text;
}

/// One structured card streamed during the turn.
final class CoachCardEvent extends CoachStreamEvent {
  /// Creates a card event.
  const CoachCardEvent(this.card);

  /// Parsed card view.
  final CoachCardView card;
}

/// Terminal event carrying the completed assistant message.
final class CoachDoneEvent extends CoachStreamEvent {
  /// Creates a done event.
  const CoachDoneEvent({required this.message});

  /// Final assistant message (text + cards + ids).
  final CoachMessageView message;
}

/// One inactive/active coach thread page for the history sheet.
///
/// Alias kept explicit so UI code reads naturally.
typedef CoachThreadPage = CoachMessagePage;

/// The Future Self endpoints the feature consumes.
abstract interface class FutureSelfGateway {
  /// `GET /api/v1/identity/profile` + `GET /api/v1/identity/goals` snapshot.
  Future<FutureSelfSnapshot> fetchSnapshot();

  /// `POST /api/v1/ai/coach/messages` — one interactive coach turn.
  Future<CoachMessageView> sendCoachMessage(String message);

  /// `POST /api/v1/ai/coach/messages` with SSE streaming (falls back to JSON).
  Stream<CoachStreamEvent> streamCoachTurn(CoachTurnRequest request);

  /// `GET /api/v1/ai/coach/threads` — history summaries (tolerant of absence).
  Future<List<CoachThreadSummary>> fetchThreads();

  /// `GET /api/v1/ai/coach/threads/{id}/messages?cursor=` — one history page.
  Future<CoachMessagePage> fetchThreadMessages(
    String threadId, {
    String? cursor,
  });

  /// Loads the latest thread's messages, or null when none/unsupported.
  Future<CoachMessagePage?> fetchLatestThread();

  /// `DELETE /api/v1/ai/coach/threads/{id}`.
  Future<void> deleteThread(String threadId);

  /// `GET /api/v1/ai/quota` — quota snapshot (tolerant of absence).
  Future<CoachQuotaView?> fetchQuota();

  /// `PUT /api/v1/identity/profile` — save North Star edits.
  Future<void> saveProfile(ProfileUpdate update);

  /// `PUT /api/v1/identity/goals` — replace the season goal tree.
  Future<void> saveGoals(GoalsUpdate update);

  /// `POST /api/v1/mcp/approvals/{id}/confirm`.
  Future<void> confirmMcpApproval(String approvalId);

  /// `POST /api/v1/mcp/approvals/{id}/deny`.
  Future<void> denyMcpApproval(String approvalId);

  /// `POST /api/v1/ai/weekly-review/run` (200 completed / 202 deferred).
  Future<WeeklyReviewRunResult> runWeeklyReview();

  /// `GET /api/v1/ai/weekly-review/latest` (404 → null).
  Future<WeeklyReviewRunResult?> fetchLatestWeeklyReview();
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
    Map<String, Object?>? profile;
    try {
      final profileResponse = await _dio.get<Object>(
        '/api/v1/identity/profile',
      );
      final data = profileResponse.data;
      profile = data is Map ? data.cast<String, Object?>() : null;
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;
    }
    var goalsRaw = const <Object?>[];
    try {
      final goalsResponse = await _dio.get<Object>('/api/v1/identity/goals');
      final data = goalsResponse.data;
      if (data is List) {
        goalsRaw = data;
      } else if (data is Map) {
        for (final key in const ['goals', 'items', 'data']) {
          final inner = data[key];
          if (inner is List) {
            goalsRaw = inner;
            break;
          }
        }
      }
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;
    }
    final vision = _parseVision(
      profile?['vision_3yr'] ??
          profile?['vision'] ??
          profile?['visionByPillar'],
    );
    String? stringField(Map<String, Object?>? map, List<String> keys) {
      if (map == null) return null;
      for (final key in keys) {
        final value = map[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      return null;
    }

    return FutureSelfSnapshot(
      antiVision:
          stringField(profile, const [
            'anti_vision_narrative',
            'anti_vision',
          ]) ??
          '',
      visionStatements: vision.statements,
      visionByPillar: vision.byPillar,
      identityStatements: _stringList(
        profile?['identity_statements'] ?? profile?['identityStatements'],
      ),
      activeSeasonName:
          stringField(profile, const [
            'active_season_name',
            'activeSeasonName',
          ]) ??
          '',
      chronotypePreset: stringField(profile, const [
        'chronotype_preset',
        'chronotypePreset',
      ]),
      realityAudit: _mapOrEmpty(
        profile?['reality_audit'] ?? profile?['realityAudit'],
      ),
      goals: [
        for (final item in goalsRaw)
          if (item is Map) GoalNode.fromJson(item.cast<String, Object?>()),
      ],
    );
  });

  @override
  Future<CoachMessageView> sendCoachMessage(String message) => _guard(() async {
    final response = await _dio.post<Object>(
      '/api/v1/ai/coach/messages',
      data: {'message': message},
      options: Options(receiveTimeout: coachTurnTimeout),
    );
    return _messageFromWire(_asMap(response.data));
  });

  @override
  Stream<CoachStreamEvent> streamCoachTurn(CoachTurnRequest request) {
    late StreamController<CoachStreamEvent> controller;
    var active = true;
    var closed = false;
    CancelToken? cancelToken;
    StreamSubscription<String>? lineSub;
    _CoachSseParser? parser;
    var doneEmitted = false;

    void closeSink() {
      if (closed) return;
      closed = true;
      if (active) controller.close();
    }

    void fail(Object error, [StackTrace? stackTrace]) {
      if (!active || closed) return;
      closed = true;
      controller
        ..addError(error, stackTrace ?? StackTrace.current)
        ..close();
    }

    void emitDone(CoachMessageView message) {
      if (doneEmitted || !active || closed) return;
      doneEmitted = true;
      controller.add(CoachDoneEvent(message: message));
      closeSink();
    }

    _CoachSseParser makeParser() => _CoachSseParser(
      onDelta: (text) {
        if (!active || closed) return;
        controller.add(CoachDeltaEvent(text));
      },
      onCard: (card) {
        if (!active || closed) return;
        controller.add(CoachCardEvent(card));
      },
      onDone: emitDone,
      onError: (failure) {
        doneEmitted = true;
        fail(failure);
      },
    );

    controller = StreamController<CoachStreamEvent>(
      onListen: () async {
        final token = CancelToken();
        cancelToken = token;
        try {
          final response = await _dio.post<ResponseBody>(
            '/api/v1/ai/coach/messages',
            data: request.toJson(),
            options: Options(
              responseType: ResponseType.stream,
              headers: const {'Accept': 'text/event-stream'},
              validateStatus: (_) => true,
              receiveTimeout: coachTurnTimeout,
            ),
            cancelToken: token,
          );
          if (!active) return;
          final body = response.data;
          final status = response.statusCode ?? 0;
          final contentType = (response.headers.value('content-type') ?? '')
              .toLowerCase();
          if (status >= 400) {
            final raw = body == null
                ? ''
                : utf8.decode(
                    await _collectBytes(body.stream),
                    allowMalformed: true,
                  );
            fail(_failureFromBody(status, response.headers, _tryJson(raw)));
            return;
          }
          if (body == null) {
            fail(
              const FutureSelfFailure(
                'empty coach stream',
                kind: FutureSelfFailureKind.serviceUnavailable,
              ),
            );
            return;
          }
          if (contentType.contains('text/event-stream')) {
            final activeParser = makeParser();
            parser = activeParser;
            final textStream = utf8.decoder.bind(body.stream);
            lineSub = textStream.listen(
              (chunk) {
                if (!active || closed) return;
                activeParser.feed(chunk);
              },
              onError: (Object error, StackTrace stackTrace) {
                if (!active) return;
                fail(
                  FutureSelfFailure(
                    'stream error: $error',
                    kind: FutureSelfFailureKind.serviceUnavailable,
                  ),
                  stackTrace,
                );
              },
              onDone: () {
                if (!active || closed) return;
                final current = parser;
                if (current == null) return;
                current.closeInput();
                if (!doneEmitted && !current.done) {
                  if (current.hasContent) {
                    current.finalize();
                  } else {
                    fail(
                      const FutureSelfFailure(
                        'empty coach stream',
                        kind: FutureSelfFailureKind.serviceUnavailable,
                      ),
                    );
                  }
                }
              },
              cancelOnError: true,
            );
            return;
          }
          final bytes = await _collectBytes(body.stream);
          if (!active) return;
          final rawText = utf8.decode(bytes, allowMalformed: true);
          final decoded = _tryJson(rawText);
          if (decoded is Map) {
            doneEmitted = true;
            controller.add(
              CoachDoneEvent(
                message: _messageFromWire(decoded.cast<String, Object?>()),
              ),
            );
            closeSink();
            return;
          }
          // Tolerate an SSE payload served without the event-stream header.
          final fallback = makeParser();
          parser = fallback
            ..feed(rawText)
            ..closeInput();
          if (!doneEmitted && !fallback.done) {
            if (fallback.hasContent) {
              fallback.finalize();
            } else {
              fail(
                const FutureSelfFailure(
                  'unreadable coach response',
                  kind: FutureSelfFailureKind.unexpected,
                ),
              );
            }
          }
        } on DioException catch (error) {
          if (!active) return;
          if (error.type == DioExceptionType.cancel) {
            fail(_failureFromDio(error));
            return;
          }
          fail(_failureFromDio(error));
        } on FutureSelfFailure catch (error) {
          fail(error);
        } on Object catch (error) {
          fail(
            FutureSelfFailure(
              'unexpected: $error',
              kind: FutureSelfFailureKind.unexpected,
            ),
          );
        }
      },
      onCancel: () async {
        active = false;
        await lineSub?.cancel();
        cancelToken?.cancel('stopped');
      },
    );
    return controller.stream;
  }

  @override
  Future<List<CoachThreadSummary>> fetchThreads() async {
    try {
      final data = await _guard(() async {
        final response = await _dio.get<Object>('/api/v1/ai/coach/threads');
        return response.data;
      });
      final rawList = switch (data) {
        List() => data,
        Map() => switch (data['threads'] ?? data['items'] ?? data['data']) {
          final List<Object?> list => list,
          _ => const <Object?>[],
        },
        _ => const <Object?>[],
      };
      return [
        for (final item in rawList)
          if (item is Map)
            CoachThreadSummary.fromJson(item.cast<String, Object?>()),
      ];
    } on FutureSelfFailure catch (failure) {
      if (failure.isMissingEndpoint) return const [];
      rethrow;
    }
  }

  @override
  Future<CoachMessagePage> fetchThreadMessages(
    String threadId, {
    String? cursor,
  }) => _guard(() async {
    final response = await _dio.get<Object>(
      '/api/v1/ai/coach/threads/$threadId/messages',
      queryParameters: {
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final data = response.data;
    var rawMessages = <Object?>[];
    String? nextCursor;
    String? responseThreadId;
    if (data is List) {
      rawMessages = data;
    } else if (data is Map) {
      final map = data.cast<String, Object?>();
      responseThreadId = _firstString(map, const ['thread_id', 'threadId']);
      nextCursor = _firstString(map, const [
        'next_cursor',
        'nextCursor',
        'cursor',
      ]);
      for (final key in const ['messages', 'items', 'data']) {
        final inner = map[key];
        if (inner is List) {
          rawMessages = inner;
          break;
        }
      }
    }
    final messages = <CoachMessageView>[];
    for (var i = 0; i < rawMessages.length; i++) {
      final item = rawMessages[i];
      if (item is Map) {
        messages.add(
          _messageFromWire(
            item.cast<String, Object?>(),
            fallbackId: '$threadId-message-$i',
          ),
        );
      }
    }
    return CoachMessagePage(
      threadId: responseThreadId ?? threadId,
      nextCursor: nextCursor,
      messages: messages,
    );
  });

  @override
  Future<CoachMessagePage?> fetchLatestThread() async {
    try {
      final threads = await fetchThreads();
      if (threads.isEmpty) return null;
      final latest = threads.first;
      final page = await fetchThreadMessages(latest.id);
      return CoachMessagePage(
        messages: page.messages,
        nextCursor: page.nextCursor,
        threadId: latest.id,
      );
    } on FutureSelfFailure catch (failure) {
      if (failure.isMissingEndpoint) return null;
      rethrow;
    }
  }

  @override
  Future<void> deleteThread(String threadId) async {
    try {
      await _guard(() async {
        await _dio.delete<Object>('/api/v1/ai/coach/threads/$threadId');
      });
    } on FutureSelfFailure catch (failure) {
      if (failure.kind == FutureSelfFailureKind.notFound ||
          failure.statusCode == 404) {
        return;
      }
      rethrow;
    }
  }

  @override
  Future<CoachQuotaView?> fetchQuota() async {
    try {
      final data = await _guard(() async {
        final response = await _dio.get<Object>('/api/v1/ai/quota');
        return response.data;
      });
      if (data is! Map) return null;
      final map = data.cast<String, Object?>();
      return CoachQuotaView(
        usedPercent: _doubleFrom(
          map['used_percent'] ??
              map['used_pct'] ??
              map['quota_used_pct'] ??
              map['usedPercent'],
        ),
        remaining: _intFrom(map['remaining'] ?? map['remaining_requests']),
        limit: _intFrom(map['limit'] ?? map['limit_requests']),
        resetsAt: _firstDate(map, const ['resets_at', 'resetsAt', 'reset_at']),
      );
    } on FutureSelfFailure catch (failure) {
      if (failure.isMissingEndpoint) return null;
      rethrow;
    }
  }

  @override
  Future<void> saveProfile(ProfileUpdate update) => _guard(() async {
    await _dio.put<Object>('/api/v1/identity/profile', data: update.toJson());
  });

  @override
  Future<void> saveGoals(GoalsUpdate update) => _guard(() async {
    await _dio.put<Object>('/api/v1/identity/goals', data: update.toJson());
  });

  @override
  Future<void> confirmMcpApproval(String approvalId) => _guard(() async {
    await _dio.post<Object>('/api/v1/mcp/approvals/$approvalId/confirm');
  });

  @override
  Future<void> denyMcpApproval(String approvalId) => _guard(() async {
    await _dio.post<Object>('/api/v1/mcp/approvals/$approvalId/deny');
  });

  @override
  Future<WeeklyReviewRunResult> runWeeklyReview() => _guard(() async {
    final response = await _dio.post<Object>(
      '/api/v1/ai/weekly-review/run',
      options: Options(
        receiveTimeout: coachTurnTimeout,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    final status = response.statusCode ?? 0;
    final data = response.data;
    if (status >= 400) {
      throw _failureFromBody(status, response.headers, data);
    }
    return _parseWeeklyReview(
      data,
      forceDeferred: status == 202,
    );
  });

  @override
  Future<WeeklyReviewRunResult?> fetchLatestWeeklyReview() async {
    try {
      final data = await _guard(() async {
        final response = await _dio.get<Object>(
          '/api/v1/ai/weekly-review/latest',
        );
        return response.data;
      });
      return _parseWeeklyReview(data);
    } on FutureSelfFailure catch (failure) {
      if (failure.kind == FutureSelfFailureKind.notFound ||
          failure.isMissingEndpoint) {
        return null;
      }
      rethrow;
    }
  }

  WeeklyReviewRunResult _parseWeeklyReview(
    Object? data, {
    bool forceDeferred = false,
  }) {
    final map = data is Map
        ? data.cast<String, Object?>()
        : const <String, Object?>{};
    final status = (_firstString(map, const ['status']) ?? '').toLowerCase();
    final rawReview = map['review'];
    final review = rawReview is Map ? rawReview.cast<String, Object?>() : map;
    final retryAfter = _intFrom(
      map['retry_after_seconds'] ?? map['retryAfterSeconds'],
    );
    final deferred =
        forceDeferred ||
        status == 'deferred' ||
        (rawReview == null && status != 'completed' && retryAfter != null);
    if (deferred) {
      return WeeklyReviewRunResult(
        completed: false,
        weekStart: _firstDate(map, const ['week_start', 'weekStart']),
        retryAfterSeconds: retryAfter,
        resetsAt: _firstDate(map, const ['resets_at', 'resetsAt']),
        quotaUsedPct: _doubleFrom(
          map['quota_used_pct'] ?? map['quotaUsedPct'],
        ),
      );
    }
    final rawCards = review['cards'];
    return WeeklyReviewRunResult(
      completed: true,
      weekStart: _firstDate(review, const ['week_start', 'weekStart']),
      message: _firstString(review, const ['message', 'headline']) ?? '',
      reviewId: _firstString(review, const ['id', 'review_id', 'reviewId']),
      cards: [
        for (final item in rawCards is List ? rawCards : const <Object?>[])
          if (item is Map) parseCoachCard(item.cast<String, Object?>()),
      ],
    );
  }

  CoachMessageView _messageFromWire(
    Map<String, Object?> data, {
    String? fallbackId,
  }) {
    final rawMessage = data['message'];
    final nested = rawMessage is Map
        ? rawMessage.cast<String, Object?>()
        : null;
    final source = nested ?? data;
    final text = nested != null
        ? (_firstString(nested, const [
                'text',
                'message',
                'content',
                'reply',
              ]) ??
              '')
        : (rawMessage is String
              ? rawMessage
              : _firstString(data, const [
                      'text',
                      'content',
                      'reply',
                      'delta',
                    ]) ??
                    '');
    final roleRaw =
        _firstString(source, const ['role', 'sender', 'author']) ??
        _firstString(data, const ['role', 'sender', 'author']) ??
        'coach';
    final role = roleRaw.toLowerCase() == 'user'
        ? CoachRole.user
        : CoachRole.coach;
    final rawCards = source['cards'] ?? data['cards'];
    final id =
        _firstString(source, const ['id', 'message_id', 'messageId']) ??
        _firstString(data, const ['message_id', 'messageId', 'id']) ??
        fallbackId ??
        'coach-${DateTime.now().microsecondsSinceEpoch}';
    return CoachMessageView(
      id: id,
      role: role,
      text: text,
      cards: [
        for (final item in rawCards is List ? rawCards : const <Object?>[])
          if (item is Map) parseCoachCard(item.cast<String, Object?>()),
      ],
      threadId:
          _firstString(source, const ['thread_id', 'threadId']) ??
          _firstString(data, const ['thread_id', 'threadId']),
      createdAt:
          _firstDate(source, const ['created_at', 'createdAt']) ??
          _firstDate(data, const ['created_at', 'createdAt']),
    );
  }

  ({List<String> statements, Map<String, String> byPillar}) _parseVision(
    Object? raw,
  ) {
    final byPillar = <String, String>{};
    final statements = <String>[];
    void add(String? pillar, Object? value) {
      String? text;
      if (value is String) {
        text = value.trim();
      } else if (value is Map) {
        final inner = value['text'] ?? value['statement'] ?? value['vision'];
        if (inner is String) text = inner.trim();
      }
      if (text == null || text.isEmpty) return;
      if (pillar != null && pillar.trim().isNotEmpty) {
        byPillar[pillar.trim()] = text;
      }
      statements.add(text);
    }

    if (raw is String) {
      add(null, raw);
    } else if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final pillar = item['pillar'] ?? item['pillar_key'] ?? item['key'];
          add(pillar is String ? pillar : null, item);
        } else {
          add(null, item);
        }
      }
    } else if (raw is Map) {
      for (final entry in raw.entries) {
        add(entry.key is String ? entry.key as String : null, entry.value);
      }
    }
    return (statements: statements, byPillar: byPillar);
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on FutureSelfFailure {
      rethrow;
    } on DioException catch (error) {
      throw _failureFromDio(error);
    } on Object catch (error) {
      throw FutureSelfFailure(
        'unexpected: $error',
        kind: FutureSelfFailureKind.unexpected,
      );
    }
  }

  FutureSelfFailure _failureFromDio(DioException error) {
    final response = error.response;
    if (response != null) {
      final status = response.statusCode;
      if (status != null && status >= 400) {
        return _failureFromBody(status, response.headers, response.data);
      }
    }
    final kind = switch (error.type) {
      DioExceptionType.cancel => FutureSelfFailureKind.cancelled,
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.unknown => FutureSelfFailureKind.offline,
      DioExceptionType.badCertificate ||
      DioExceptionType.badResponse ||
      DioExceptionType.transformTimeout => FutureSelfFailureKind.server,
    };
    return FutureSelfFailure(
      '${error.type.name}: ${error.message ?? ''}',
      kind: kind,
    );
  }

  FutureSelfFailure _failureFromBody(
    int status,
    Headers? headers,
    Object? body,
  ) {
    final data = body is Map
        ? body.cast<String, Object?>()
        : (body is String ? _tryJson(body) : null);
    final map = data is Map ? data.cast<String, Object?>() : null;
    final code = map == null
        ? null
        : _firstString(map, const ['code', 'error_code', 'type']);
    final detail =
        (map == null
            ? null
            : _firstString(map, const [
                'detail',
                'message',
                'title',
                'error',
              ])) ??
        (body is String && body.trim().isNotEmpty ? body.trim() : null) ??
        'HTTP $status';
    final retryAfter =
        (map == null
            ? null
            : _intFrom(
                map['retry_after_seconds'] ??
                    map['retryAfterSeconds'] ??
                    map['retry_after'],
              )) ??
        int.tryParse(headers?.value('retry-after') ?? '');
    final resetsAt =
        (map == null
            ? null
            : _firstDate(map, const ['resets_at', 'resetsAt'])) ??
        _parseUnixSeconds(headers?.value('x-ratelimit-reset'));
    final normalizedCode = (code ?? '').toLowerCase();
    final kind = switch (status) {
      429 => FutureSelfFailureKind.quota,
      404 => FutureSelfFailureKind.notFound,
      400 || 422 => FutureSelfFailureKind.validation,
      _
          when normalizedCode.contains('quota') ||
              normalizedCode.contains('rate_limit') ||
              normalizedCode.contains('rate-limit') =>
        FutureSelfFailureKind.quota,
      _ when normalizedCode.contains('not_found') =>
        FutureSelfFailureKind.notFound,
      _
          when normalizedCode.contains('validation') ||
              normalizedCode.contains('invalid') =>
        FutureSelfFailureKind.validation,
      _
          when status >= 500 ||
              normalizedCode.contains('provider') ||
              normalizedCode.contains('unavailable') ||
              normalizedCode.contains('timeout') =>
        FutureSelfFailureKind.serviceUnavailable,
      _ => FutureSelfFailureKind.server,
    };
    return FutureSelfFailure(
      detail,
      kind: kind,
      statusCode: status,
      code: code,
      retryAfterSeconds: retryAfter,
      resetsAt: resetsAt,
    );
  }

  DateTime? _parseUnixSeconds(String? raw) {
    if (raw == null) return null;
    final seconds = int.tryParse(raw.trim());
    if (seconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }

  Future<Uint8List> _collectBytes(Stream<Uint8List> stream) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  Map<String, dynamic> _asMap(Object? data) {
    if (data is Map) return data.cast<String, dynamic>();
    if (data is String) {
      final decoded = _tryJson(data);
      if (decoded is Map) return decoded.cast<String, dynamic>();
    }
    throw const FutureSelfFailure('expected a JSON object body');
  }

  Object? _tryJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    try {
      return jsonDecode(trimmed);
    } on Object {
      return null;
    }
  }

  List<String> _stringList(Object? raw) {
    if (raw is List) {
      return [
        for (final item in raw)
          if (item is String && item.trim().isNotEmpty) item.trim(),
      ];
    }
    if (raw is String && raw.trim().isNotEmpty) return [raw.trim()];
    return const [];
  }

  Map<String, Object?> _mapOrEmpty(Object? raw) {
    if (raw is Map) return raw.cast<String, Object?>();
    return const {};
  }
}

String? _firstString(Map<String, Object?> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

DateTime? _firstDate(Map<String, Object?> json, List<String> keys) {
  for (final key in keys) {
    final parsed = parseFutureSelfDate(json[key]);
    if (parsed != null) return parsed;
  }
  return null;
}

int? _intFrom(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? _doubleFrom(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

/// Incremental SSE/NDJSON parser for one coach turn.
class _CoachSseParser {
  _CoachSseParser({
    required this.onDelta,
    required this.onCard,
    required this.onDone,
    required this.onError,
  });

  final void Function(String text) onDelta;
  final void Function(CoachCardView card) onCard;
  final void Function(CoachMessageView message) onDone;
  final void Function(FutureSelfFailure failure) onError;

  String _lineBuffer = '';
  String _event = '';
  final List<String> _dataLines = [];
  String _accumulated = '';
  final List<CoachCardView> _cards = [];
  String? _threadId;
  String? _messageId;
  DateTime? _createdAt;
  bool _done = false;
  bool failed = false;

  /// True once a terminal event or error was processed.
  bool get done => _done;

  /// True when any delta, card or identifier was received.
  bool get hasContent =>
      _accumulated.isNotEmpty ||
      _cards.isNotEmpty ||
      _messageId != null ||
      _threadId != null;

  /// Feeds a decoded text chunk.
  void feed(String chunk) {
    if (_done) return;
    _lineBuffer += chunk;
    while (true) {
      final newline = _lineBuffer.indexOf('\n');
      if (newline < 0) break;
      var line = _lineBuffer.substring(0, newline);
      _lineBuffer = _lineBuffer.substring(newline + 1);
      if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
      _processLine(line);
      if (_done) break;
    }
  }

  /// Flushes the final partial line and emits a done event when content exists.
  void closeInput() {
    if (_done) return;
    if (_lineBuffer.isNotEmpty) {
      var line = _lineBuffer;
      _lineBuffer = '';
      if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
      _processLine(line);
    }
    if (_done) return;
    _dispatch();
    if (!_done && hasContent) finalize();
  }

  /// Emits the done event from accumulated deltas/cards.
  void finalize() {
    if (_done) return;
    if (!hasContent) return;
    _emitDone();
  }

  void _processLine(String line) {
    if (line.isEmpty) {
      _dispatch();
      return;
    }
    if (line.startsWith(':')) return; // heartbeat/comment
    final colon = line.indexOf(':');
    final field = colon < 0 ? line : line.substring(0, colon);
    var value = colon < 0 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    switch (field) {
      case 'event':
        _event = value;
      case 'data':
        _dataLines.add(value);
      case 'id':
      case 'retry':
        break;
      default:
        // NDJSON line with no SSE framing.
        final trimmed = line.trim();
        if (trimmed.startsWith('{')) {
          _handleEvent('', trimmed);
        }
    }
  }

  void _dispatch() {
    if (_dataLines.isEmpty && _event.isEmpty) return;
    final eventName = _event;
    final rawData = _dataLines.join('\n');
    _event = '';
    _dataLines.clear();
    if (rawData.trim().isEmpty) {
      if (eventName.trim().toLowerCase() == 'done') {
        _emitDone();
      }
      return;
    }
    _handleEvent(eventName, rawData);
  }

  void _handleEvent(String eventName, String rawData) {
    if (_done) return;
    Object? decoded;
    try {
      decoded = jsonDecode(rawData);
    } on Object {
      decoded = rawData;
    }
    final map = decoded is Map ? decoded.cast<String, Object?>() : null;
    var kind = eventName.trim().toLowerCase();
    if (kind.isEmpty || kind == 'message') {
      final explicit = map == null
          ? null
          : _firstString(map, const ['event', 'type']);
      if (explicit != null && explicit.toLowerCase() != 'message') {
        kind = explicit.toLowerCase();
      } else if (map != null && _looksFinal(map)) {
        kind = 'done';
      } else if (map != null &&
          (map['card'] is Map ||
              (map['kind'] is String &&
                  map['kind'] != 'delta' &&
                  map['kind'] != 'message'))) {
        kind = 'card';
      } else {
        kind = 'delta';
      }
    }
    if (kind == 'delta' || kind == 'token' || kind == 'chunk') {
      if (decoded is String) {
        _addDelta(decoded);
        return;
      }
      if (map != null) {
        final text = _firstString(map, const [
          'delta',
          'text',
          'token',
          'content',
        ]);
        if (text != null) {
          _addDelta(text);
          return;
        }
        if (_looksFinal(map)) {
          _handleDone(map);
        }
      }
      return;
    }
    if (kind == 'card' || kind == 'card_delta') {
      _handleCard(map);
      return;
    }
    if (kind == 'done' ||
        kind == 'complete' ||
        kind == 'completed' ||
        kind == 'final') {
      if (map != null) {
        _handleDone(map);
      } else {
        _emitDone();
      }
      return;
    }
    if (kind == 'error' || kind == 'failed') {
      _handleError(map, decoded);
    }
    // Ping/unknown event: ignore without failing the stream.
  }

  bool _looksFinal(Map<String, Object?> map) =>
      map['done'] == true ||
      map.containsKey('cards') ||
      map.containsKey('message') ||
      map.containsKey('message_id') ||
      map.containsKey('messageId');

  void _addDelta(String text) {
    if (text.isEmpty) return;
    _accumulated += text;
    onDelta(text);
  }

  void _handleCard(Map<String, Object?>? map) {
    if (map == null) return;
    final rawCard = map['card'];
    final cardMap = rawCard is Map ? rawCard.cast<String, Object?>() : map;
    final card = parseCoachCard(cardMap);
    if (card is UnknownCoachCardView) return;
    _cards.add(card);
    onCard(card);
  }

  void _handleDone(Map<String, Object?> map) {
    final rawMessage = map['message'];
    final nested = rawMessage is Map
        ? rawMessage.cast<String, Object?>()
        : null;
    final text = nested != null
        ? _firstString(nested, const ['text', 'message', 'content'])
        : (rawMessage is String
              ? rawMessage
              : _firstString(map, const ['text', 'content', 'reply']));
    if (text != null && text.isNotEmpty) {
      _accumulated = text;
    }
    final rawCards = nested?['cards'] ?? map['cards'];
    if (rawCards is List) {
      _cards
        ..clear()
        ..addAll([
          for (final item in rawCards)
            if (item is Map) parseCoachCard(item.cast<String, Object?>()),
        ]);
    }
    _threadId =
        _firstString(map, const ['thread_id', 'threadId']) ??
        (nested != null
            ? _firstString(nested, const ['thread_id', 'threadId'])
            : null) ??
        _threadId;
    _messageId =
        _firstString(map, const ['message_id', 'messageId']) ??
        (nested != null
            ? _firstString(nested, const ['id', 'message_id', 'messageId'])
            : _firstString(map, const ['id'])) ??
        _messageId;
    _createdAt =
        _firstDate(map, const ['created_at', 'createdAt']) ??
        (nested != null
            ? _firstDate(nested, const ['created_at', 'createdAt'])
            : null) ??
        _createdAt;
    _emitDone();
  }

  void _handleError(Map<String, Object?>? map, Object? decoded) {
    final code = map == null
        ? null
        : _firstString(map, const ['code', 'error_code', 'type']);
    final detail =
        (map == null
            ? null
            : _firstString(map, const ['detail', 'message', 'error'])) ??
        (decoded is String ? decoded : 'coach stream error');
    final status = map == null
        ? null
        : _intFrom(map['status'] ?? map['status_code']);
    final retryAfter = map == null
        ? null
        : _intFrom(
            map['retry_after_seconds'] ??
                map['retryAfterSeconds'] ??
                map['retry_after'],
          );
    final resetsAt = map == null
        ? null
        : _firstDate(map, const ['resets_at', 'resetsAt']);
    final normalized = (code ?? '').toLowerCase();
    final FutureSelfFailureKind kind;
    if (status == 429 ||
        normalized.contains('quota') ||
        normalized.contains('rate_limit') ||
        normalized.contains('rate-limit')) {
      kind = FutureSelfFailureKind.quota;
    } else if (status == 400 ||
        status == 422 ||
        normalized.contains('validation') ||
        normalized.contains('invalid')) {
      kind = FutureSelfFailureKind.validation;
    } else if (status == 404 || normalized.contains('not_found')) {
      kind = FutureSelfFailureKind.notFound;
    } else if ((status != null && status >= 500) ||
        normalized.contains('provider') ||
        normalized.contains('unavailable') ||
        normalized.contains('timeout')) {
      kind = FutureSelfFailureKind.serviceUnavailable;
    } else {
      kind = FutureSelfFailureKind.server;
    }
    failed = true;
    _done = true;
    onError(
      FutureSelfFailure(
        detail,
        kind: kind,
        statusCode: status,
        code: code,
        retryAfterSeconds: retryAfter,
        resetsAt: resetsAt,
      ),
    );
  }

  void _emitDone() {
    if (_done) return;
    _done = true;
    onDone(
      CoachMessageView(
        id: _messageId ?? 'coach-${DateTime.now().microsecondsSinceEpoch}',
        role: CoachRole.coach,
        text: _accumulated,
        cards: List.unmodifiable(_cards),
        threadId: _threadId,
        createdAt: _createdAt,
      ),
    );
  }
}

/// Application-wide Future Self gateway.
@Riverpod(keepAlive: true)
FutureSelfGateway futureSelfGateway(Ref ref) {
  ref.watch(authSessionProvider);
  return DioFutureSelfGateway(ref.watch(dioProvider));
}
