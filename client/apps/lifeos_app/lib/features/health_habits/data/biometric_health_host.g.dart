// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'biometric_health_host.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The host seam provider.

@ProviderFor(biometricHealthHost)
final biometricHealthHostProvider = BiometricHealthHostProvider._();

/// The host seam provider.

final class BiometricHealthHostProvider
    extends
        $FunctionalProvider<
          BiometricHealthHost,
          BiometricHealthHost,
          BiometricHealthHost
        >
    with $Provider<BiometricHealthHost> {
  /// The host seam provider.
  BiometricHealthHostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'biometricHealthHostProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$biometricHealthHostHash();

  @$internal
  @override
  $ProviderElement<BiometricHealthHost> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BiometricHealthHost create(Ref ref) {
    return biometricHealthHost(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BiometricHealthHost value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BiometricHealthHost>(value),
    );
  }
}

String _$biometricHealthHostHash() =>
    r'9a08cd9df60c2cc67c7881dfed47123fdcebe968';
