// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'regimen_stack_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads and mutates the Regimen & Labs section.

@ProviderFor(RegimenStackController)
final regimenStackControllerProvider = RegimenStackControllerProvider._();

/// Loads and mutates the Regimen & Labs section.
final class RegimenStackControllerProvider
    extends $AsyncNotifierProvider<RegimenStackController, RegimenStackState> {
  /// Loads and mutates the Regimen & Labs section.
  RegimenStackControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'regimenStackControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$regimenStackControllerHash();

  @$internal
  @override
  RegimenStackController create() => RegimenStackController();
}

String _$regimenStackControllerHash() =>
    r'7db1ba20176e30245380c6dd22aa885c269cf1ee';

/// Loads and mutates the Regimen & Labs section.

abstract class _$RegimenStackController
    extends $AsyncNotifier<RegimenStackState> {
  FutureOr<RegimenStackState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<RegimenStackState>, RegimenStackState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<RegimenStackState>, RegimenStackState>,
              AsyncValue<RegimenStackState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
