// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'finance_capture_host.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The host seam provider.

@ProviderFor(financeCaptureHost)
final financeCaptureHostProvider = FinanceCaptureHostProvider._();

/// The host seam provider.

final class FinanceCaptureHostProvider
    extends
        $FunctionalProvider<
          FinanceCaptureHost,
          FinanceCaptureHost,
          FinanceCaptureHost
        >
    with $Provider<FinanceCaptureHost> {
  /// The host seam provider.
  FinanceCaptureHostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'financeCaptureHostProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$financeCaptureHostHash();

  @$internal
  @override
  $ProviderElement<FinanceCaptureHost> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FinanceCaptureHost create(Ref ref) {
    return financeCaptureHost(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FinanceCaptureHost value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FinanceCaptureHost>(value),
    );
  }
}

String _$financeCaptureHostHash() =>
    r'b4b919055b32f245bdaca2d42cb390655358314f';
