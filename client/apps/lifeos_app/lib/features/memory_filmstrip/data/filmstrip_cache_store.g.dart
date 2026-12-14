// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'filmstrip_cache_store.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The typed store bound to the signed-in account.

@ProviderFor(filmstripCacheStore)
final filmstripCacheStoreProvider = FilmstripCacheStoreProvider._();

/// The typed store bound to the signed-in account.

final class FilmstripCacheStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<FilmstripCacheStore>,
          FilmstripCacheStore,
          FutureOr<FilmstripCacheStore>
        >
    with
        $FutureModifier<FilmstripCacheStore>,
        $FutureProvider<FilmstripCacheStore> {
  /// The typed store bound to the signed-in account.
  FilmstripCacheStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filmstripCacheStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filmstripCacheStoreHash();

  @$internal
  @override
  $FutureProviderElement<FilmstripCacheStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FilmstripCacheStore> create(Ref ref) {
    return filmstripCacheStore(ref);
  }
}

String _$filmstripCacheStoreHash() =>
    r'4094679493e2599e1bd3d6ae4be671f7b7aa2629';
