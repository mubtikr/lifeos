// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'menubar_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The telemetry gateway over the JWT-bearing Dio transport.

@ProviderFor(telemetryGateway)
final telemetryGatewayProvider = TelemetryGatewayProvider._();

/// The telemetry gateway over the JWT-bearing Dio transport.

final class TelemetryGatewayProvider
    extends
        $FunctionalProvider<
          TelemetryGateway,
          TelemetryGateway,
          TelemetryGateway
        >
    with $Provider<TelemetryGateway> {
  /// The telemetry gateway over the JWT-bearing Dio transport.
  TelemetryGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'telemetryGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$telemetryGatewayHash();

  @$internal
  @override
  $ProviderElement<TelemetryGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TelemetryGateway create(Ref ref) {
    return telemetryGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TelemetryGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TelemetryGateway>(value),
    );
  }
}

String _$telemetryGatewayHash() => r'b2bb94e3c9d2c06f1722ee82696c4aded95e6b3d';

/// The native daemon seam (no-op off macOS).

@ProviderFor(nativeTelemetryHost)
final nativeTelemetryHostProvider = NativeTelemetryHostProvider._();

/// The native daemon seam (no-op off macOS).

final class NativeTelemetryHostProvider
    extends
        $FunctionalProvider<
          NativeTelemetryHost,
          NativeTelemetryHost,
          NativeTelemetryHost
        >
    with $Provider<NativeTelemetryHost> {
  /// The native daemon seam (no-op off macOS).
  NativeTelemetryHostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nativeTelemetryHostProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nativeTelemetryHostHash();

  @$internal
  @override
  $ProviderElement<NativeTelemetryHost> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NativeTelemetryHost create(Ref ref) {
    return nativeTelemetryHost(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NativeTelemetryHost value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NativeTelemetryHost>(value),
    );
  }
}

String _$nativeTelemetryHostHash() =>
    r'eddd51c12f0d8b4b3624fd7e0f57c9b63a33ae93';

/// The pill status publisher.

@ProviderFor(menubarStatusPublisher)
final menubarStatusPublisherProvider = MenubarStatusPublisherProvider._();

/// The pill status publisher.

final class MenubarStatusPublisherProvider
    extends
        $FunctionalProvider<
          MenubarStatusPublisher,
          MenubarStatusPublisher,
          MenubarStatusPublisher
        >
    with $Provider<MenubarStatusPublisher> {
  /// The pill status publisher.
  MenubarStatusPublisherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'menubarStatusPublisherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$menubarStatusPublisherHash();

  @$internal
  @override
  $ProviderElement<MenubarStatusPublisher> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MenubarStatusPublisher create(Ref ref) {
    return menubarStatusPublisher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MenubarStatusPublisher value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MenubarStatusPublisher>(value),
    );
  }
}

String _$menubarStatusPublisherHash() =>
    r'a86aca5826b98e0546f030305b0e1db94f2399b7';
