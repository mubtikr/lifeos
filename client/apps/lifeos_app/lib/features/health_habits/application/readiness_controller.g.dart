// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'readiness_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Persists the manual subjective rating and keeps the readiness seam live.

@ProviderFor(ReadinessController)
final readinessControllerProvider = ReadinessControllerProvider._();

/// Persists the manual subjective rating and keeps the readiness seam live.
final class ReadinessControllerProvider
    extends $AsyncNotifierProvider<ReadinessController, ReadinessState?> {
  /// Persists the manual subjective rating and keeps the readiness seam live.
  ReadinessControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readinessControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readinessControllerHash();

  @$internal
  @override
  ReadinessController create() => ReadinessController();
}

String _$readinessControllerHash() =>
    r'b13ce7b0c0ae01c686ef3a6d95686257b554d4de';

/// Persists the manual subjective rating and keeps the readiness seam live.

abstract class _$ReadinessController extends $AsyncNotifier<ReadinessState?> {
  FutureOr<ReadinessState?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ReadinessState?>, ReadinessState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ReadinessState?>, ReadinessState?>,
              AsyncValue<ReadinessState?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
