// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'knowledge_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide Knowledge repository.

@ProviderFor(knowledgeRepository)
final knowledgeRepositoryProvider = KnowledgeRepositoryProvider._();

/// Application-wide Knowledge repository.

final class KnowledgeRepositoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<KnowledgeRepository>,
          KnowledgeRepository,
          FutureOr<KnowledgeRepository>
        >
    with
        $FutureModifier<KnowledgeRepository>,
        $FutureProvider<KnowledgeRepository> {
  /// Application-wide Knowledge repository.
  KnowledgeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'knowledgeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$knowledgeRepositoryHash();

  @$internal
  @override
  $FutureProviderElement<KnowledgeRepository> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<KnowledgeRepository> create(Ref ref) {
    return knowledgeRepository(ref);
  }
}

String _$knowledgeRepositoryHash() =>
    r'c4bc0c8b1faff58059cbc429f0429a50cc0d7755';
