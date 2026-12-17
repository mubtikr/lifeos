// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'war_room_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The telemetry/context gateway over the JWT-bearing Dio transport.

@ProviderFor(warRoomGateway)
final warRoomGatewayProvider = WarRoomGatewayProvider._();

/// The telemetry/context gateway over the JWT-bearing Dio transport.

final class WarRoomGatewayProvider
    extends $FunctionalProvider<WarRoomGateway, WarRoomGateway, WarRoomGateway>
    with $Provider<WarRoomGateway> {
  /// The telemetry/context gateway over the JWT-bearing Dio transport.
  WarRoomGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'warRoomGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$warRoomGatewayHash();

  @$internal
  @override
  $ProviderElement<WarRoomGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WarRoomGateway create(Ref ref) {
    return warRoomGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WarRoomGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WarRoomGateway>(value),
    );
  }
}

String _$warRoomGatewayHash() => r'c94b8e45d43a628f8069e1c4831a7a1f3b5b345c';

/// The session-cached repository behind the gateway.

@ProviderFor(warRoomRepository)
final warRoomRepositoryProvider = WarRoomRepositoryProvider._();

/// The session-cached repository behind the gateway.

final class WarRoomRepositoryProvider
    extends
        $FunctionalProvider<
          WarRoomRepository,
          WarRoomRepository,
          WarRoomRepository
        >
    with $Provider<WarRoomRepository> {
  /// The session-cached repository behind the gateway.
  WarRoomRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'warRoomRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$warRoomRepositoryHash();

  @$internal
  @override
  $ProviderElement<WarRoomRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WarRoomRepository create(Ref ref) {
    return warRoomRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WarRoomRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WarRoomRepository>(value),
    );
  }
}

String _$warRoomRepositoryHash() => r'0f0841ff756b947c89e7205a51a5c4bd87b5aefe';

/// Loads the dashboard, drives section selection, the palette and the review.

@ProviderFor(WarRoomController)
final warRoomControllerProvider = WarRoomControllerProvider._();

/// Loads the dashboard, drives section selection, the palette and the review.
final class WarRoomControllerProvider
    extends $AsyncNotifierProvider<WarRoomController, WarRoomState> {
  /// Loads the dashboard, drives section selection, the palette and the review.
  WarRoomControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'warRoomControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$warRoomControllerHash();

  @$internal
  @override
  WarRoomController create() => WarRoomController();
}

String _$warRoomControllerHash() => r'b2f4bc70d2633662f88318539a1b43a3f1f31912';

/// Loads the dashboard, drives section selection, the palette and the review.

abstract class _$WarRoomController extends $AsyncNotifier<WarRoomState> {
  FutureOr<WarRoomState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<WarRoomState>, WarRoomState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<WarRoomState>, WarRoomState>,
              AsyncValue<WarRoomState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
