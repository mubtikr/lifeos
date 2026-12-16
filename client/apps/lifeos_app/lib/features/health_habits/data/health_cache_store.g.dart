// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The health cache bound to the signed-in account.

@ProviderFor(healthCacheStore)
final healthCacheStoreProvider = HealthCacheStoreProvider._();

/// The health cache bound to the signed-in account.

final class HealthCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<HealthCacheStore>,
          HealthCacheStore,
          FutureOr<HealthCacheStore>
        >
    with $FutureModifier<HealthCacheStore>, $FutureProvider<HealthCacheStore> {
  /// The health cache bound to the signed-in account.
  HealthCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'healthCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$healthCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<HealthCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HealthCacheStore> create(Ref ref) {
    return healthCacheStore(ref);
  }
}

String _$healthCacheStoreHash() => r'1640888e18c84231bbfc67a289f3c5b825917cc3';
