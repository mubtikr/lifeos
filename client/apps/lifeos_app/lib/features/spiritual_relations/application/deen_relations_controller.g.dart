// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'deen_relations_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads and mutates the Deen & Relations Deep View.

@ProviderFor(DeenRelationsController)
final deenRelationsControllerProvider = DeenRelationsControllerProvider._();

/// Loads and mutates the Deen & Relations Deep View.
final class DeenRelationsControllerProvider
    extends
        $AsyncNotifierProvider<DeenRelationsController, DeenRelationsState> {
  /// Loads and mutates the Deen & Relations Deep View.
  DeenRelationsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deenRelationsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deenRelationsControllerHash();

  @$internal
  @override
  DeenRelationsController create() => DeenRelationsController();
}

String _$deenRelationsControllerHash() =>
    r'74855244f5881c774b03be2677a584190c79afdd';

/// Loads and mutates the Deen & Relations Deep View.

abstract class _$DeenRelationsController
    extends $AsyncNotifier<DeenRelationsState> {
  FutureOr<DeenRelationsState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<DeenRelationsState>, DeenRelationsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DeenRelationsState>, DeenRelationsState>,
              AsyncValue<DeenRelationsState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
