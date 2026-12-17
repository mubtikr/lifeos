// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'coach_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Drives the interactive coach chat.

@ProviderFor(CoachThread)
final coachThreadProvider = CoachThreadProvider._();

/// Drives the interactive coach chat.
final class CoachThreadProvider
    extends $NotifierProvider<CoachThread, CoachThreadState> {
  /// Drives the interactive coach chat.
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

String _$coachThreadHash() => r'0df30d818d15f3e4c6183f306f8176374e43c732';

/// Drives the interactive coach chat.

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
