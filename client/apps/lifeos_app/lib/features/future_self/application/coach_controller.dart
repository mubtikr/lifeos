/// Coach chat thread state (TASK-404; Doc 07 §6.4; T-P2-02 / T-W5-03).
library;

import 'dart:async';

import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'coach_controller.g.dart';

const Object _unsetCoachField = Object();

/// The live coach thread plus its sending / failure flags.
@immutable
class CoachThreadState {
  /// Creates a thread state.
  const CoachThreadState({
    this.messages = const [],
    this.sending = false,
    this.failed = false,
    this.failureKind,
    this.retryAfterSeconds,
    this.resetsAt,
    this.stopped = false,
    this.threadId,
    this.nextCursor,
    this.loadingEarlier = false,
    this.historyFailed = false,
    this.loadingThread = false,
  });

  /// Messages in render order.
  final List<CoachMessageView> messages;

  /// True while a System 2 reply is in flight (typing or streaming).
  final bool sending;

  /// True when the last send failed (the inline Retry face).
  final bool failed;

  /// Classified failure for distinct calm copy (offline/quota/service/...).
  final FutureSelfFailureKind? failureKind;

  /// Seconds until a quota-limited request may be retried.
  final int? retryAfterSeconds;

  /// Instant when quota resets, when supplied by the server.
  final DateTime? resetsAt;

  /// True when the user stopped the in-flight reply.
  final bool stopped;

  /// Server thread id, when the conversation is persisted.
  final String? threadId;

  /// Cursor for the next older page of messages.
  final String? nextCursor;

  /// True while older messages are loading.
  final bool loadingEarlier;

  /// True when loading older messages failed.
  final bool historyFailed;

  /// True while another thread's history is loading.
  final bool loadingThread;

  /// True when an assistant message is currently streaming.
  bool get streaming => messages.any((message) => message.streaming);

  /// True when the last assistant bubble has no text yet (typing state).
  bool get awaitingFirstToken {
    if (!sending) return false;
    if (messages.isEmpty) return true;
    final last = messages.last;
    return last.role == CoachRole.coach && last.streaming && last.text.isEmpty;
  }

  /// Returns a copy with selected fields replaced (nullable fields clear with
  /// an explicit `null`).
  CoachThreadState copyWith({
    List<CoachMessageView>? messages,
    bool? sending,
    bool? failed,
    Object? failureKind = _unsetCoachField,
    Object? retryAfterSeconds = _unsetCoachField,
    Object? resetsAt = _unsetCoachField,
    bool? stopped,
    Object? threadId = _unsetCoachField,
    Object? nextCursor = _unsetCoachField,
    bool? loadingEarlier,
    bool? historyFailed,
    bool? loadingThread,
  }) => CoachThreadState(
    messages: messages ?? this.messages,
    sending: sending ?? this.sending,
    failed: failed ?? this.failed,
    failureKind: identical(failureKind, _unsetCoachField)
        ? this.failureKind
        : failureKind as FutureSelfFailureKind?,
    retryAfterSeconds: identical(retryAfterSeconds, _unsetCoachField)
        ? this.retryAfterSeconds
        : retryAfterSeconds as int?,
    resetsAt: identical(resetsAt, _unsetCoachField)
        ? this.resetsAt
        : resetsAt as DateTime?,
    stopped: stopped ?? this.stopped,
    threadId: identical(threadId, _unsetCoachField)
        ? this.threadId
        : threadId as String?,
    nextCursor: identical(nextCursor, _unsetCoachField)
        ? this.nextCursor
        : nextCursor as String?,
    loadingEarlier: loadingEarlier ?? this.loadingEarlier,
    historyFailed: historyFailed ?? this.historyFailed,
    loadingThread: loadingThread ?? this.loadingThread,
  );
}

/// Drives the interactive coach chat (streaming, threads, retry/regenerate).
@Riverpod(keepAlive: true)
class CoachThread extends _$CoachThread {
  String? _lastText;
  int _sequence = 0;
  int _delivery = 0;
  StreamSubscription<CoachStreamEvent>? _subscription;
  Completer<bool>? _activeCompleter;

  @override
  CoachThreadState build() {
    ref.onDispose(() {
      _delivery += 1;
      _subscription?.cancel();
      _subscription = null;
      if (_activeCompleter != null && !_activeCompleter!.isCompleted) {
        _activeCompleter!.complete(false);
      }
      _activeCompleter = null;
    });
    return const CoachThreadState();
  }

  /// Seeds the thread from the cached conversation on first load.
  void hydrate(
    List<CoachMessageView> messages, {
    String? threadId,
    String? nextCursor,
  }) {
    final hasMeta = threadId != null || nextCursor != null;
    if (state.messages.isEmpty && messages.isNotEmpty) {
      state = CoachThreadState(
        messages: messages,
        threadId: threadId ?? state.threadId,
        nextCursor: nextCursor,
      );
    } else if (state.messages.isEmpty && hasMeta) {
      state = state.copyWith(threadId: threadId, nextCursor: nextCursor);
    }
  }

  /// Sends [raw] to `POST /api/v1/ai/coach/messages`, streaming the reply.
  ///
  /// Returns true when a reply completed, false on failure/stop/empty input.
  Future<bool> send(String raw, {String? contextPillar}) async {
    final text = raw.trim();
    if (text.isEmpty || state.sending) return false;
    _sequence += 1;
    final userMessage = CoachMessageView(
      id: 'user-$_sequence-${DateTime.now().microsecondsSinceEpoch}',
      role: CoachRole.user,
      text: text,
    );
    _lastText = text;
    state = state.copyWith(
      messages: [...state.messages, userMessage],
      sending: true,
      failed: false,
      failureKind: null,
      retryAfterSeconds: null,
      resetsAt: null,
      stopped: false,
      historyFailed: false,
    );
    return _deliver(text, contextPillar: contextPillar);
  }

  /// Retries the last failed/stopped prompt without duplicating the user turn.
  Future<bool> retryLast({String? contextPillar}) async {
    final text = _lastText;
    if (text == null || state.sending) return false;
    state = state.copyWith(
      failed: false,
      failureKind: null,
      retryAfterSeconds: null,
      resetsAt: null,
      stopped: false,
    );
    return _deliver(text, contextPillar: contextPillar);
  }

  /// Replaces the last assistant reply (or failure) with a fresh reply,
  /// keeping the user's message intact.
  Future<bool> regenerateLast({String? contextPillar}) async {
    if (state.sending) return false;
    final messages = [...state.messages];
    var lastUserIndex = -1;
    for (var i = messages.length - 1; i >= 0; i--) {
      if (messages[i].role == CoachRole.user) {
        lastUserIndex = i;
        break;
      }
    }
    if (lastUserIndex == -1) return false;
    final text = messages[lastUserIndex].text;
    final trimmed = messages.sublist(0, lastUserIndex + 1);
    _lastText = text;
    state = state.copyWith(
      messages: trimmed,
      sending: true,
      failed: false,
      failureKind: null,
      retryAfterSeconds: null,
      resetsAt: null,
      stopped: false,
      historyFailed: false,
    );
    return _deliver(text, contextPillar: contextPillar);
  }

  /// Stops the in-flight reply, keeping any partial text that already arrived.
  void stop() {
    if (!state.sending) return;
    _cancelActive();
    final updated = <CoachMessageView>[];
    for (final message in state.messages) {
      if (message.streaming) {
        if (message.text.trim().isEmpty && message.cards.isEmpty) continue;
        updated.add(message.copyWith(streaming: false));
      } else {
        updated.add(message);
      }
    }
    state = state.copyWith(
      messages: updated,
      sending: false,
      stopped: true,
      failed: false,
      failureKind: null,
      retryAfterSeconds: null,
      resetsAt: null,
    );
  }

  /// Starts a brand-new conversation (clears the bubble list and thread id).
  void newConversation() {
    _cancelActive();
    _lastText = null;
    state = const CoachThreadState();
  }

  /// Opens another thread's history, returning null on success or the failure.
  Future<FutureSelfFailure?> openThread(CoachThreadSummary summary) async {
    _cancelActive();
    state = state.copyWith(
      loadingThread: true,
      failed: false,
      failureKind: null,
      retryAfterSeconds: null,
      resetsAt: null,
      stopped: false,
    );
    try {
      final page = await ref
          .read(futureSelfGatewayProvider)
          .fetchThreadMessages(summary.id);
      _lastText = null;
      state = CoachThreadState(
        messages: page.messages,
        threadId: page.threadId ?? summary.id,
        nextCursor: page.nextCursor,
      );
      return null;
    } on FutureSelfFailure catch (failure) {
      state = state.copyWith(loadingThread: false);
      return failure;
    }
  }

  /// Loads the next older page of messages for the current thread.
  Future<bool> loadEarlier() async {
    final cursor = state.nextCursor;
    final threadId = state.threadId;
    if (cursor == null ||
        threadId == null ||
        state.loadingEarlier ||
        state.sending) {
      return false;
    }
    state = state.copyWith(loadingEarlier: true, historyFailed: false);
    try {
      final page = await ref
          .read(futureSelfGatewayProvider)
          .fetchThreadMessages(threadId, cursor: cursor);
      state = state.copyWith(
        messages: [...page.messages, ...state.messages],
        nextCursor: page.nextCursor,
        loadingEarlier: false,
        historyFailed: false,
      );
      return true;
    } on FutureSelfFailure {
      state = state.copyWith(loadingEarlier: false, historyFailed: true);
      return false;
    }
  }

  /// Deletes a thread; clears the live conversation when it was the active one.
  Future<FutureSelfFailure?> deleteThread(String threadId) async {
    try {
      await ref.read(futureSelfGatewayProvider).deleteThread(threadId);
      if (state.threadId == threadId) {
        newConversation();
      }
      return null;
    } on FutureSelfFailure catch (failure) {
      return failure;
    }
  }

  /// Records the server thread id/cursor after the screen loads a latest thread.
  void setThreadMetadata({String? threadId, String? nextCursor}) {
    if (state.messages.isEmpty) return;
    state = state.copyWith(threadId: threadId, nextCursor: nextCursor);
  }

  void _cancelActive() {
    _delivery += 1;
    _subscription?.cancel();
    _subscription = null;
    final pending = _activeCompleter;
    _activeCompleter = null;
    if (pending != null && !pending.isCompleted) pending.complete(false);
  }

  Future<bool> _deliver(String text, {String? contextPillar}) async {
    final deliveryId = ++_delivery;
    final placeholderId =
        'coach-pending-$deliveryId-${DateTime.now().microsecondsSinceEpoch}';
    final placeholder = CoachMessageView(
      id: placeholderId,
      role: CoachRole.coach,
      text: '',
      streaming: true,
      threadId: state.threadId,
    );
    state = state.copyWith(
      messages: [...state.messages, placeholder],
      sending: true,
      failed: false,
      failureKind: null,
      retryAfterSeconds: null,
      resetsAt: null,
      stopped: false,
    );
    final completer = Completer<bool>();
    _activeCompleter = completer;
    void complete(bool value) {
      if (identical(_activeCompleter, completer)) _activeCompleter = null;
      if (!completer.isCompleted) completer.complete(value);
    }

    void handleDone(CoachMessageView reply) {
      if (deliveryId != _delivery) return;
      final normalized = reply.copyWith(streaming: false);
      final hasPlaceholder = state.messages.any((m) => m.id == placeholderId);
      final updated = [
        for (final message in state.messages)
          if (message.id == placeholderId) normalized else message,
        if (!hasPlaceholder) normalized,
      ];
      state = state.copyWith(
        messages: updated,
        sending: false,
        failed: false,
        failureKind: null,
        retryAfterSeconds: null,
        resetsAt: null,
        stopped: false,
        threadId: normalized.threadId ?? state.threadId,
      );
      complete(true);
    }

    void handleFailure(Object error, [StackTrace? stackTrace]) {
      if (deliveryId != _delivery) return;
      final failure = error is FutureSelfFailure
          ? error
          : FutureSelfFailure(
              'unexpected: $error',
              kind: FutureSelfFailureKind.unexpected,
            );
      if (failure.kind == FutureSelfFailureKind.cancelled) {
        final updated = state.messages
            .where((message) => message.id != placeholderId)
            .toList(growable: false);
        state = state.copyWith(
          messages: updated,
          sending: false,
          stopped: true,
          failed: false,
          failureKind: null,
        );
        complete(false);
        return;
      }
      final updated = state.messages
          .where((message) => message.id != placeholderId)
          .toList(growable: false);
      state = state.copyWith(
        messages: updated,
        sending: false,
        failed: true,
        failureKind: failure.kind,
        retryAfterSeconds: failure.retryAfterSeconds,
        resetsAt: failure.resetsAt,
        stopped: false,
      );
      complete(false);
    }

    void appendDelta(String delta) {
      if (deliveryId != _delivery) return;
      state = state.copyWith(
        messages: [
          for (final message in state.messages)
            if (message.id == placeholderId)
              message.copyWith(text: message.text + delta, streaming: true)
            else
              message,
        ],
      );
    }

    void appendCard(CoachCardView card) {
      if (deliveryId != _delivery) return;
      state = state.copyWith(
        messages: [
          for (final message in state.messages)
            if (message.id == placeholderId)
              message.copyWith(
                cards: [...message.cards, card],
                streaming: true,
              )
            else
              message,
        ],
      );
    }

    final gateway = ref.read(futureSelfGatewayProvider);
    final request = CoachTurnRequest(
      message: text,
      threadId: state.threadId,
      clientMessageId: newFutureSelfId(),
      contextPillar: contextPillar,
    );
    unawaited(_subscription?.cancel());
    _subscription = gateway
        .streamCoachTurn(request)
        .listen(
          (event) {
            if (deliveryId != _delivery) return;
            switch (event) {
              case CoachDeltaEvent(text: final delta):
                appendDelta(delta);
              case CoachCardEvent(:final card):
                appendCard(card);
              case CoachDoneEvent(message: final reply):
                handleDone(reply);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            handleFailure(error, stackTrace);
          },
          onDone: () {
            if (deliveryId != _delivery) return;
            if (completer.isCompleted) return;
            CoachMessageView? pending;
            for (final message in state.messages) {
              if (message.id == placeholderId) {
                pending = message;
                break;
              }
            }
            if (pending != null &&
                (pending.text.isNotEmpty || pending.cards.isNotEmpty)) {
              handleDone(pending);
            } else {
              handleFailure(
                const FutureSelfFailure(
                  'stream ended before a reply arrived',
                  kind: FutureSelfFailureKind.serviceUnavailable,
                ),
              );
            }
          },
          cancelOnError: true,
        );
    return completer.future;
  }
}
