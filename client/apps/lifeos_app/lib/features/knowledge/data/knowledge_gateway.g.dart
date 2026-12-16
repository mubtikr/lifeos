// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'knowledge_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide Knowledge gateway.

@ProviderFor(knowledgeGateway)
final knowledgeGatewayProvider = KnowledgeGatewayProvider._();

/// Application-wide Knowledge gateway.

final class KnowledgeGatewayProvider
    extends
        $FunctionalProvider<
          KnowledgeGateway,
          KnowledgeGateway,
          KnowledgeGateway
        >
    with $Provider<KnowledgeGateway> {
  /// Application-wide Knowledge gateway.
  KnowledgeGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'knowledgeGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$knowledgeGatewayHash();

  @$internal
  @override
  $ProviderElement<KnowledgeGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  KnowledgeGateway create(Ref ref) {
    return knowledgeGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KnowledgeGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KnowledgeGateway>(value),
    );
  }
}

String _$knowledgeGatewayHash() => r'df7cbc6da90fd2faf0781f3a93c721834bf83256';
