// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'morning_ritual_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Morning Highlight Ritual controller.

@ProviderFor(MorningRitual)
final morningRitualProvider = MorningRitualProvider._();

/// The Morning Highlight Ritual controller.
final class MorningRitualProvider
    extends $AsyncNotifierProvider<MorningRitual, MorningRitualState> {
  /// The Morning Highlight Ritual controller.
  MorningRitualProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'morningRitualProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$morningRitualHash();

  @$internal
  @override
  MorningRitual create() => MorningRitual();
}

String _$morningRitualHash() => r'802cd9782e0ab6ad5b42f0cc0a2b6dfad590686b';

/// The Morning Highlight Ritual controller.

abstract class _$MorningRitual extends $AsyncNotifier<MorningRitualState> {
  FutureOr<MorningRitualState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<MorningRitualState>, MorningRitualState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<MorningRitualState>, MorningRitualState>,
              AsyncValue<MorningRitualState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
