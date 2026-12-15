// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'bypass_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Drives the three bypass channels from channel choice to the Emergency pass.

@ProviderFor(BypassController)
final bypassControllerProvider = BypassControllerProvider._();

/// Drives the three bypass channels from channel choice to the Emergency pass.
final class BypassControllerProvider
    extends $NotifierProvider<BypassController, BypassFlowState> {
  /// Drives the three bypass channels from channel choice to the Emergency pass.
  BypassControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bypassControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bypassControllerHash();

  @$internal
  @override
  BypassController create() => BypassController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BypassFlowState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BypassFlowState>(value),
    );
  }
}

String _$bypassControllerHash() => r'0acdf178615c3e3b2ebfed58a9485e8a325dadf1';

/// Drives the three bypass channels from channel choice to the Emergency pass.

abstract class _$BypassController extends $Notifier<BypassFlowState> {
  BypassFlowState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BypassFlowState, BypassFlowState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BypassFlowState, BypassFlowState>,
              BypassFlowState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
