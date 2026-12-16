// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide Memory Inspector repository.

@ProviderFor(memoryRepository)
final memoryRepositoryProvider = MemoryRepositoryProvider._();

/// Application-wide Memory Inspector repository.

final class MemoryRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<MemoryRepository>,
          MemoryRepository,
          FutureOr<MemoryRepository>
        >
    with $FutureModifier<MemoryRepository>, $FutureProvider<MemoryRepository> {
  /// Application-wide Memory Inspector repository.
  MemoryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memoryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memoryRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<MemoryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<MemoryRepository> create(Ref ref) {
    return memoryRepository(ref);
  }
}

String _$memoryRepositoryHash() => r'931bca78ff970210cb92af2de097baf3d9843ba5';
