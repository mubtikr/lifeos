// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'focus_shield_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Owns the shield state and every Pigeon `FocusShieldService` call.

@ProviderFor(FocusShieldController)
final focusShieldControllerProvider = FocusShieldControllerProvider._();

/// Owns the shield state and every Pigeon `FocusShieldService` call.
final class FocusShieldControllerProvider
    extends $NotifierProvider<FocusShieldController, FocusShieldState> {
  /// Owns the shield state and every Pigeon `FocusShieldService` call.
  FocusShieldControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'focusShieldControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$focusShieldControllerHash();

  @$internal
  @override
  FocusShieldController create() => FocusShieldController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FocusShieldState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FocusShieldState>(value),
    );
  }
}

String _$focusShieldControllerHash() =>
    r'ed2c900891ddb0b908361f6806abfa0c9c07f3eb';

/// Owns the shield state and every Pigeon `FocusShieldService` call.

abstract class _$FocusShieldController extends $Notifier<FocusShieldState> {
  FocusShieldState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FocusShieldState, FocusShieldState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FocusShieldState, FocusShieldState>,
              FocusShieldState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
