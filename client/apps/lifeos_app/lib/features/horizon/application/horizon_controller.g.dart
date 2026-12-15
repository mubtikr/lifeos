// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'horizon_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Builds the Horizon timeline from the backend and the offline cache.

@ProviderFor(HorizonController)
final horizonControllerProvider = HorizonControllerProvider._();

/// Builds the Horizon timeline from the backend and the offline cache.
final class HorizonControllerProvider
    extends $AsyncNotifierProvider<HorizonController, HorizonState> {
  /// Builds the Horizon timeline from the backend and the offline cache.
  HorizonControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'horizonControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$horizonControllerHash();

  @$internal
  @override
  HorizonController create() => HorizonController();
}

String _$horizonControllerHash() => r'450a536a3887d03485ac28d124d10df6d798f695';

/// Builds the Horizon timeline from the backend and the offline cache.

abstract class _$HorizonController extends $AsyncNotifier<HorizonState> {
  FutureOr<HorizonState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<HorizonState>, HorizonState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<HorizonState>, HorizonState>,
              AsyncValue<HorizonState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
