// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'coach_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Drives the interactive coach chat (streaming, threads, retry/regenerate).

@ProviderFor(CoachThread)
final coachThreadProvider = CoachThreadProvider._();

/// Drives the interactive coach chat (streaming, threads, retry/regenerate).
final class CoachThreadProvider
    extends $NotifierProvider<CoachThread, CoachThreadState> {
  /// Drives the interactive coach chat (streaming, threads, retry/regenerate).
  CoachThreadProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'coachThreadProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$coachThreadHash();

  @$internal
  @override
  CoachThread create() => CoachThread();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CoachThreadState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CoachThreadState>(value),
    );
  }
}

String _$coachThreadHash() => r'a71e30ae994d4650be6756c666ec585ef545886d';

/// Drives the interactive coach chat (streaming, threads, retry/regenerate).

abstract class _$CoachThread extends $Notifier<CoachThreadState> {
  CoachThreadState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CoachThreadState, CoachThreadState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CoachThreadState, CoachThreadState>,
              CoachThreadState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
