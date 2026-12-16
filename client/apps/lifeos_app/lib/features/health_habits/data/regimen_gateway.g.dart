// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'regimen_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide regimen/lab gateway over the authenticated Dio.

@ProviderFor(regimenGateway)
final regimenGatewayProvider = RegimenGatewayProvider._();

/// Application-wide regimen/lab gateway over the authenticated Dio.

final class RegimenGatewayProvider
    extends $FunctionalProvider<RegimenGateway, RegimenGateway, RegimenGateway>
    with $Provider<RegimenGateway> {
  /// Application-wide regimen/lab gateway over the authenticated Dio.
  RegimenGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'regimenGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$regimenGatewayHash();

  @$internal
  @override
  $ProviderElement<RegimenGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RegimenGateway create(Ref ref) {
    return regimenGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RegimenGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RegimenGateway>(value),
    );
  }
}

String _$regimenGatewayHash() => r'8084ffdf2fa324e085312c33faea501796e664bd';
