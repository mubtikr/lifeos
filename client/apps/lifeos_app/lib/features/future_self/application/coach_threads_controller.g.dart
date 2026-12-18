// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'coach_threads_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Lazily loads coach thread summaries for the history sheet.

@ProviderFor(CoachThreads)
final coachThreadsProvider = CoachThreadsProvider._();

/// Lazily loads coach thread summaries for the history sheet.
final class CoachThreadsProvider
    extends $NotifierProvider<CoachThreads, CoachThreadsState> {
  /// Lazily loads coach thread summaries for the history sheet.
  CoachThreadsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'coachThreadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$coachThreadsHash();

  @$internal
  @override
  CoachThreads create() => CoachThreads();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CoachThreadsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CoachThreadsState>(value),
    );
  }
}

String _$coachThreadsHash() => r'1ec63dd67db8cc0ed63204969b0e3fd9ea8688ba';

/// Lazily loads coach thread summaries for the history sheet.

abstract class _$CoachThreads extends $Notifier<CoachThreadsState> {
  CoachThreadsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CoachThreadsState, CoachThreadsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CoachThreadsState, CoachThreadsState>,
              CoachThreadsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
