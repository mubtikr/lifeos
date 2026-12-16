// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'memory_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide Memory Inspector gateway.

@ProviderFor(memoryGateway)
final memoryGatewayProvider = MemoryGatewayProvider._();

/// Application-wide Memory Inspector gateway.

final class MemoryGatewayProvider
    extends $FunctionalProvider<MemoryGateway, MemoryGateway, MemoryGateway>
    with $Provider<MemoryGateway> {
  /// Application-wide Memory Inspector gateway.
  MemoryGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memoryGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memoryGatewayHash();

  @$internal
  @override
  $ProviderElement<MemoryGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MemoryGateway create(Ref ref) {
    return memoryGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MemoryGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MemoryGateway>(value),
    );
  }
}

String _$memoryGatewayHash() => r'd24a36851cc231f6714e5d05609da46775e22f53';
