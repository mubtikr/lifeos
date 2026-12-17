/// Coach chat thread state (TASK-404; Doc 07 §6.4).
library;

import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'coach_controller.g.dart';

/// The live coach thread plus its sending / failure flags.
@immutable
class CoachThreadState {
  /// Creates a thread state.
  const CoachThreadState({
    this.messages = const [],
    this.sending = false,
    this.failed = false,
  });

  /// Messages in render order.
  final List<CoachMessageView> messages;

  /// True while a System 2 reply is in flight.
  final bool sending;

  /// True when the last send failed (the inline Retry face).
  final bool failed;
}

/// Drives the interactive coach chat.
@Riverpod(keepAlive: true)
class CoachThread extends _$CoachThread {
  String? _lastText;
  int _sequence = 0;

  @override
  CoachThreadState build() => const CoachThreadState();

  /// Seeds the thread from the cached conversation on first load.
  void hydrate(List<CoachMessageView> messages) {
    if (state.messages.isEmpty && messages.isNotEmpty) {
      state = CoachThreadState(messages: messages);
    }
  }

  /// Sends [raw] to `POST /api/v1/ai/coach/messages`.
  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || state.sending) return;
    _sequence += 1;
    final userMessage = CoachMessageView(
      id: 'user-$_sequence-${DateTime.now().microsecondsSinceEpoch}',
      role: CoachRole.user,
      text: text,
    );
    state = CoachThreadState(
      messages: [...state.messages, userMessage],
      sending: true,
    );
    _lastText = text;
    await _deliver(text);
  }

  /// Retries the last failed prompt without duplicating the user bubble.
  Future<void> retryLast() async {
    final text = _lastText;
    if (text == null || state.sending) return;
    state = CoachThreadState(messages: state.messages, sending: true);
    await _deliver(text);
  }

  Future<void> _deliver(String text) async {
    try {
      final reply = await ref
          .read(futureSelfGatewayProvider)
          .sendCoachMessage(text);
      state = CoachThreadState(messages: [...state.messages, reply]);
    } on FutureSelfFailure {
      state = CoachThreadState(messages: state.messages, failed: true);
    }
  }
}
