// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spiritual_relations_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide Deen & Relations repository.

@ProviderFor(spiritualRelationsRepository)
final spiritualRelationsRepositoryProvider =
    SpiritualRelationsRepositoryProvider._();

/// Application-wide Deen & Relations repository.

final class SpiritualRelationsRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<SpiritualRelationsRepository>,
          SpiritualRelationsRepository,
          FutureOr<SpiritualRelationsRepository>
        >
    with
        $FutureModifier<SpiritualRelationsRepository>,
        $FutureProvider<SpiritualRelationsRepository> {
  /// Application-wide Deen & Relations repository.
  SpiritualRelationsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spiritualRelationsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spiritualRelationsRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<SpiritualRelationsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SpiritualRelationsRepository> create(Ref ref) {
    return spiritualRelationsRepository(ref);
  }
}

String _$spiritualRelationsRepositoryHash() =>
    r'bbabbb8d3f35f762f790b63ff25d31840c8eda89';
