// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'evening_ritual_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Evening Shutdown controller.

@ProviderFor(EveningRitual)
final eveningRitualProvider = EveningRitualProvider._();

/// The Evening Shutdown controller.
final class EveningRitualProvider
    extends $AsyncNotifierProvider<EveningRitual, EveningRitualState> {
  /// The Evening Shutdown controller.
  EveningRitualProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'eveningRitualProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$eveningRitualHash();

  @$internal
  @override
  EveningRitual create() => EveningRitual();
}

String _$eveningRitualHash() => r'723553ee360c6269faa6c931b0b87f789bc464ab';

/// The Evening Shutdown controller.

abstract class _$EveningRitual extends $AsyncNotifier<EveningRitualState> {
  FutureOr<EveningRitualState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<EveningRitualState>, EveningRitualState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<EveningRitualState>, EveningRitualState>,
              AsyncValue<EveningRitualState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
