// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_inspector_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Loads and mutates the AI Memory Inspector.

@ProviderFor(MemoryInspectorController)
final memoryInspectorControllerProvider = MemoryInspectorControllerProvider._();

/// Loads and mutates the AI Memory Inspector.
final class MemoryInspectorControllerProvider
    extends
        $AsyncNotifierProvider<
          MemoryInspectorController,
          MemoryInspectorState
        > {
  /// Loads and mutates the AI Memory Inspector.
  MemoryInspectorControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memoryInspectorControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memoryInspectorControllerHash();

  @$internal
  @override
  MemoryInspectorController create() => MemoryInspectorController();
}

String _$memoryInspectorControllerHash() =>
    r'89664ca4db67e5c0ba85b744b61a9aea31de6e5c';

/// Loads and mutates the AI Memory Inspector.

abstract class _$MemoryInspectorController
    extends $AsyncNotifier<MemoryInspectorState> {
  FutureOr<MemoryInspectorState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<MemoryInspectorState>, MemoryInspectorState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<MemoryInspectorState>,
                MemoryInspectorState
              >,
              AsyncValue<MemoryInspectorState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
