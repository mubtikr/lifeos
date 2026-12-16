// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'spiritual_relations_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide Deen & Relations gateway.

@ProviderFor(spiritualRelationsGateway)
final spiritualRelationsGatewayProvider = SpiritualRelationsGatewayProvider._();

/// Application-wide Deen & Relations gateway.

final class SpiritualRelationsGatewayProvider
    extends
        $FunctionalProvider<
          SpiritualRelationsGateway,
          SpiritualRelationsGateway,
          SpiritualRelationsGateway
        >
    with $Provider<SpiritualRelationsGateway> {
  /// Application-wide Deen & Relations gateway.
  SpiritualRelationsGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spiritualRelationsGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spiritualRelationsGatewayHash();

  @$internal
  @override
  $ProviderElement<SpiritualRelationsGateway> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SpiritualRelationsGateway create(Ref ref) {
    return spiritualRelationsGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpiritualRelationsGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpiritualRelationsGateway>(value),
    );
  }
}

String _$spiritualRelationsGatewayHash() =>
    r'9261cb941955dbddab7cc74f73522208bf8abb2e';
