// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'future_self_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide Future Self gateway.

@ProviderFor(futureSelfGateway)
final futureSelfGatewayProvider = FutureSelfGatewayProvider._();

/// Application-wide Future Self gateway.

final class FutureSelfGatewayProvider
    extends
        $FunctionalProvider<
          FutureSelfGateway,
          FutureSelfGateway,
          FutureSelfGateway
        >
    with $Provider<FutureSelfGateway> {
  /// Application-wide Future Self gateway.
  FutureSelfGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'futureSelfGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$futureSelfGatewayHash();

  @$internal
  @override
  $ProviderElement<FutureSelfGateway> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FutureSelfGateway create(Ref ref) {
    return futureSelfGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FutureSelfGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FutureSelfGateway>(value),
    );
  }
}

String _$futureSelfGatewayHash() => r'e402c49d2c562ac211772ad110877eb14fe8c394';
