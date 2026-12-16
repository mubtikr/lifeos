// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'knowledge_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The knowledge cache bound to the signed-in account.

@ProviderFor(knowledgeCacheStore)
final knowledgeCacheStoreProvider = KnowledgeCacheStoreProvider._();

/// The knowledge cache bound to the signed-in account.

final class KnowledgeCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<KnowledgeCacheStore>,
          KnowledgeCacheStore,
          FutureOr<KnowledgeCacheStore>
        >
    with
        $FutureModifier<KnowledgeCacheStore>,
        $FutureProvider<KnowledgeCacheStore> {
  /// The knowledge cache bound to the signed-in account.
  KnowledgeCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'knowledgeCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$knowledgeCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<KnowledgeCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<KnowledgeCacheStore> create(Ref ref) {
    return knowledgeCacheStore(ref);
  }
}

String _$knowledgeCacheStoreHash() =>
    r'9a5902b986fb5bc6547e8c14f0f1e025279c9b0e';
