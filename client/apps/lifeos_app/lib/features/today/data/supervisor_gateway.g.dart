// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'supervisor_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The gateway bound to the signed-in account.

@ProviderFor(supervisorGateway)
final supervisorGatewayProvider = SupervisorGatewayProvider._();

/// The gateway bound to the signed-in account.

final class SupervisorGatewayProvider
    extends
        $FunctionalProvider<
          SupervisorGateway,
          SupervisorGateway,
          SupervisorGateway
        >
    with $Provider<SupervisorGateway> {
  /// The gateway bound to the signed-in account.
  SupervisorGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supervisorGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supervisorGatewayHash();

  @$internal
  @override
  $ProviderElement<SupervisorGateway> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SupervisorGateway create(Ref ref) {
    return supervisorGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SupervisorGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SupervisorGateway>(value),
    );
  }
}

String _$supervisorGatewayHash() => r'2f3a0663999f69f18b65e4feb42c14853ac29b4b';
