// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'today_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The typed store bound to the signed-in account.

@ProviderFor(todayCacheStore)
final todayCacheStoreProvider = TodayCacheStoreProvider._();

/// The typed store bound to the signed-in account.

final class TodayCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<TodayCacheStore>,
          TodayCacheStore,
          FutureOr<TodayCacheStore>
        >
    with $FutureModifier<TodayCacheStore>, $FutureProvider<TodayCacheStore> {
  /// The typed store bound to the signed-in account.
  TodayCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<TodayCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TodayCacheStore> create(Ref ref) {
    return todayCacheStore(ref);
  }
}

String _$todayCacheStoreHash() => r'51b21216f1b5852ac7cc0a843626e0b2f674523c';
