// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The finance cache bound to the signed-in account.

@ProviderFor(financeCacheStore)
final financeCacheStoreProvider = FinanceCacheStoreProvider._();

/// The finance cache bound to the signed-in account.

final class FinanceCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<FinanceCacheStore>,
          FinanceCacheStore,
          FutureOr<FinanceCacheStore>
        >
    with
        $FutureModifier<FinanceCacheStore>,
        $FutureProvider<FinanceCacheStore> {
  /// The finance cache bound to the signed-in account.
  FinanceCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'financeCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$financeCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<FinanceCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FinanceCacheStore> create(Ref ref) {
    return financeCacheStore(ref);
  }
}

String _$financeCacheStoreHash() => r'5bf367f68b9b064512d9c182f0c96364c6113fc4';
