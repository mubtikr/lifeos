// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spiritual_relations_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The spiritual-relations cache bound to the signed-in account.

@ProviderFor(spiritualRelationsCacheStore)
final spiritualRelationsCacheStoreProvider =
    SpiritualRelationsCacheStoreProvider._();

/// The spiritual-relations cache bound to the signed-in account.

final class SpiritualRelationsCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<SpiritualRelationsCacheStore>,
          SpiritualRelationsCacheStore,
          FutureOr<SpiritualRelationsCacheStore>
        >
    with
        $FutureModifier<SpiritualRelationsCacheStore>,
        $FutureProvider<SpiritualRelationsCacheStore> {
  /// The spiritual-relations cache bound to the signed-in account.
  SpiritualRelationsCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spiritualRelationsCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spiritualRelationsCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<SpiritualRelationsCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SpiritualRelationsCacheStore> create(Ref ref) {
    return spiritualRelationsCacheStore(ref);
  }
}

String _$spiritualRelationsCacheStoreHash() =>
    r'e7ee9597780c7de4bec474b461007d015fb60b8b';
