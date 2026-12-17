// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'future_self_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads the Future Self snapshot online-first with encrypted cache fallback.

@ProviderFor(FutureSelfController)
final futureSelfControllerProvider = FutureSelfControllerProvider._();

/// Loads the Future Self snapshot online-first with encrypted cache fallback.
final class FutureSelfControllerProvider
    extends $AsyncNotifierProvider<FutureSelfController, FutureSelfState> {
  /// Loads the Future Self snapshot online-first with encrypted cache fallback.
  FutureSelfControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'futureSelfControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$futureSelfControllerHash();

  @$internal
  @override
  FutureSelfController create() => FutureSelfController();
}

String _$futureSelfControllerHash() =>
    r'c64fc1dcb6b6866c00c1c432c484ca4c9dbc4b2e';

/// Loads the Future Self snapshot online-first with encrypted cache fallback.

abstract class _$FutureSelfController extends $AsyncNotifier<FutureSelfState> {
  FutureOr<FutureSelfState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FutureSelfState>, FutureSelfState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FutureSelfState>, FutureSelfState>,
              AsyncValue<FutureSelfState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
