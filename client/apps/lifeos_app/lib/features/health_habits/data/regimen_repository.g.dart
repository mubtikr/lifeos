// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'regimen_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide regimen repository.

@ProviderFor(regimenRepository)
final regimenRepositoryProvider = RegimenRepositoryProvider._();

/// Application-wide regimen repository.

final class RegimenRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<RegimenRepository>,
          RegimenRepository,
          FutureOr<RegimenRepository>
        >
    with
        $FutureModifier<RegimenRepository>,
        $FutureProvider<RegimenRepository> {
  /// Application-wide regimen repository.
  RegimenRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'regimenRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$regimenRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<RegimenRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RegimenRepository> create(Ref ref) {
    return regimenRepository(ref);
  }
}

String _$regimenRepositoryHash() => r'4c323ae96cd8fab457db3de8ca6d4f496deeeb06';
