// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_habits_gateway.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Application-wide health gateway over the authenticated Dio.

@ProviderFor(healthHabitsGateway)
final healthHabitsGatewayProvider = HealthHabitsGatewayProvider._();

/// Application-wide health gateway over the authenticated Dio.

final class HealthHabitsGatewayProvider
    extends
        $FunctionalProvider<
          HealthHabitsGateway,
          HealthHabitsGateway,
          HealthHabitsGateway
        >
    with $Provider<HealthHabitsGateway> {
  /// Application-wide health gateway over the authenticated Dio.
  HealthHabitsGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'healthHabitsGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$healthHabitsGatewayHash();

  @$internal
  @override
  $ProviderElement<HealthHabitsGateway> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HealthHabitsGateway create(Ref ref) {
    return healthHabitsGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HealthHabitsGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HealthHabitsGateway>(value),
    );
  }
}

String _$healthHabitsGatewayHash() =>
    r'42a4c28605268e5ae9798dad1c3e05b0496e6e49';
