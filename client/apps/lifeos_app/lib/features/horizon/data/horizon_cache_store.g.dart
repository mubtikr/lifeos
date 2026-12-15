// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'horizon_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The cache bound to the signed-in account.

@ProviderFor(horizonCacheStore)
final horizonCacheStoreProvider = HorizonCacheStoreProvider._();

/// The cache bound to the signed-in account.

final class HorizonCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<HorizonCacheStore>,
          HorizonCacheStore,
          FutureOr<HorizonCacheStore>
        >
    with
        $FutureModifier<HorizonCacheStore>,
        $FutureProvider<HorizonCacheStore> {
  /// The cache bound to the signed-in account.
  HorizonCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'horizonCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$horizonCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<HorizonCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HorizonCacheStore> create(Ref ref) {
    return horizonCacheStore(ref);
  }
}

String _$horizonCacheStoreHash() => r'4e14df0562aa4307c452181625aef3252385faa7';
