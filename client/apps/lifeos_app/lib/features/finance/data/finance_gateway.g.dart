// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide finance gateway (authenticated Dio, TASK-204B plan D2).

@ProviderFor(financeGateway)
final financeGatewayProvider = FinanceGatewayProvider._();

/// Application-wide finance gateway (authenticated Dio, TASK-204B plan D2).

final class FinanceGatewayProvider
    extends $FunctionalProvider<FinanceGateway, FinanceGateway, FinanceGateway>
    with $Provider<FinanceGateway> {
  /// Application-wide finance gateway (authenticated Dio, TASK-204B plan D2).
  FinanceGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'financeGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$financeGatewayHash();

  @$internal
  @override
  $ProviderElement<FinanceGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FinanceGateway create(Ref ref) {
    return financeGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FinanceGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FinanceGateway>(value),
    );
  }
}

String _$financeGatewayHash() => r'd4e019b356a095d5726270a40b84d292d5bb7fb5';
