// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'time_focus_gateway_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The gateway over the JWT-bearing Dio transport.

@ProviderFor(timeFocusGateway)
final timeFocusGatewayProvider = TimeFocusGatewayProvider._();

/// The gateway over the JWT-bearing Dio transport.

final class TimeFocusGatewayProvider
    extends
        $FunctionalProvider<
          TimeFocusGateway,
          TimeFocusGateway,
          TimeFocusGateway
        >
    with $Provider<TimeFocusGateway> {
  /// The gateway over the JWT-bearing Dio transport.
  TimeFocusGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'timeFocusGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$timeFocusGatewayHash();

  @$internal
  @override
  $ProviderElement<TimeFocusGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TimeFocusGateway create(Ref ref) {
    return timeFocusGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TimeFocusGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TimeFocusGateway>(value),
    );
  }
}

String _$timeFocusGatewayHash() => r'30b988d4b94036ea8465366709a68b99648187d6';
