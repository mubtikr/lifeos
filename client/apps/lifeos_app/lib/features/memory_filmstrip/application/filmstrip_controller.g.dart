// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'filmstrip_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Builds the strip from the network with a cached-week fallback.

@ProviderFor(Filmstrip)
final filmstripProvider = FilmstripProvider._();

/// Builds the strip from the network with a cached-week fallback.
final class FilmstripProvider
    extends $AsyncNotifierProvider<Filmstrip, FilmstripState> {
  /// Builds the strip from the network with a cached-week fallback.
  FilmstripProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filmstripProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filmstripHash();

  @$internal
  @override
  Filmstrip create() => Filmstrip();
}

String _$filmstripHash() => r'1b18160b476cf23146c9790db0876d543f2b4cbd';

/// Builds the strip from the network with a cached-week fallback.

abstract class _$Filmstrip extends $AsyncNotifier<FilmstripState> {
  FutureOr<FilmstripState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<FilmstripState>, FilmstripState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<FilmstripState>, FilmstripState>,
              AsyncValue<FilmstripState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
