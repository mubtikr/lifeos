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
    r'd2a1d8bde66530eb7d8eb5b9d86313b20c40efb1';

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
