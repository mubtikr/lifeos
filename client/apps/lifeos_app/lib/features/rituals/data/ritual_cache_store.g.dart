// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ritual_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The typed store bound to the signed-in account.

@ProviderFor(ritualCacheStore)
final ritualCacheStoreProvider = RitualCacheStoreProvider._();

/// The typed store bound to the signed-in account.

final class RitualCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<RitualCacheStore>,
          RitualCacheStore,
          FutureOr<RitualCacheStore>
        >
    with $FutureModifier<RitualCacheStore>, $FutureProvider<RitualCacheStore> {
  /// The typed store bound to the signed-in account.
  RitualCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ritualCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ritualCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<RitualCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RitualCacheStore> create(Ref ref) {
    return ritualCacheStore(ref);
  }
}

String _$ritualCacheStoreHash() => r'1f45fd5e9827159a6863bfbb3d9100821f90a59a';
