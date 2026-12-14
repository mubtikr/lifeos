// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scoped_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The cache bound to the signed-in account.

@ProviderFor(scopedCacheStore)
final scopedCacheStoreProvider = ScopedCacheStoreProvider._();

/// The cache bound to the signed-in account.

final class ScopedCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScopedCacheStore>,
          ScopedCacheStore,
          FutureOr<ScopedCacheStore>
        >
    with $FutureModifier<ScopedCacheStore>, $FutureProvider<ScopedCacheStore> {
  /// The cache bound to the signed-in account.
  ScopedCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scopedCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scopedCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<ScopedCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ScopedCacheStore> create(Ref ref) {
    return scopedCacheStore(ref);
  }
}

String _$scopedCacheStoreHash() => r'c22398bb0a213dd79c469ba0e7512ad375dd2e3f';
