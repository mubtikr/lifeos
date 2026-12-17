// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'future_self_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Future Self cache bound to the signed-in account.

@ProviderFor(futureSelfCacheStore)
final futureSelfCacheStoreProvider = FutureSelfCacheStoreProvider._();

/// The Future Self cache bound to the signed-in account.

final class FutureSelfCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<FutureSelfCache>,
          FutureSelfCache,
          FutureOr<FutureSelfCache>
        >
    with $FutureModifier<FutureSelfCache>, $FutureProvider<FutureSelfCache> {
  /// The Future Self cache bound to the signed-in account.
  FutureSelfCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'futureSelfCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$futureSelfCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<FutureSelfCache> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FutureSelfCache> create(Ref ref) {
    return futureSelfCacheStore(ref);
  }
}

String _$futureSelfCacheStoreHash() =>
    r'd4462b9c7b6deb19ee0b574d74d6bd1b3f572932';
