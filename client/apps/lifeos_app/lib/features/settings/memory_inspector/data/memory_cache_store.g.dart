// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The memory cache bound to the signed-in account.

@ProviderFor(memoryCacheStore)
final memoryCacheStoreProvider = MemoryCacheStoreProvider._();

/// The memory cache bound to the signed-in account.

final class MemoryCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<MemoryCacheStore>,
          MemoryCacheStore,
          FutureOr<MemoryCacheStore>
        >
    with $FutureModifier<MemoryCacheStore>, $FutureProvider<MemoryCacheStore> {
  /// The memory cache bound to the signed-in account.
  MemoryCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memoryCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memoryCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<MemoryCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MemoryCacheStore> create(Ref ref) {
    return memoryCacheStore(ref);
  }
}

String _$memoryCacheStoreHash() => r'6ffed834fb9af13ee8cbd0036896f925255dbfbb';
