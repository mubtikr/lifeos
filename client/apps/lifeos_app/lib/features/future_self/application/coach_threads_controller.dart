/// Coach conversation history list state (T-P2-02 / T-W5-03).
///
/// Loaded lazily when the history sheet opens so ordinary Future Self renders
/// never trigger extra network calls.
library;

import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'coach_threads_controller.g.dart';

/// History sheet state: summaries + loading/error flags.
@immutable
class CoachThreadsState {
  /// Creates a threads state.
  const CoachThreadsState({
    this.threads = const [],
    this.loading = false,
    this.loaded = false,
    this.failureKind,
  });

  /// Thread summaries, newest first.
  final List<CoachThreadSummary> threads;

  /// True while the list is loading.
  final bool loading;

  /// True once at least one load attempt completed.
  final bool loaded;

  /// Failure classification of the last load, when it failed.
  final FutureSelfFailureKind? failureKind;
}

/// Lazily loads coach thread summaries for the history sheet.
@Riverpod(keepAlive: true)
class CoachThreads extends _$CoachThreads {
  @override
  CoachThreadsState build() => const CoachThreadsState();

  /// Loads (or reloads) the thread list from the gateway.
  Future<void> load() async {
    if (state.loading) return;
    state = CoachThreadsState(
      threads: state.threads,
      loading: true,
      loaded: state.loaded,
    );
    try {
      final threads = await ref.read(futureSelfGatewayProvider).fetchThreads();
      state = CoachThreadsState(threads: threads, loaded: true);
    } on FutureSelfFailure catch (failure) {
      state = CoachThreadsState(
        threads: state.threads,
        loaded: true,
        failureKind: failure.kind,
      );
    }
  }

  /// Drops a deleted thread from the cached list.
  void remove(String threadId) {
    state = CoachThreadsState(
      threads: [
        for (final thread in state.threads)
          if (thread.id != threadId) thread,
      ],
      loaded: state.loaded,
      failureKind: state.failureKind,
    );
  }

  /// Clears the list (used after starting a new conversation).
  void reset() => state = const CoachThreadsState();
}
