// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lifeos_api.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Contract endpoints that need no session (login/register/reset/pairing).

@ProviderFor(authApi)
final authApiProvider = AuthApiProvider._();

/// Contract endpoints that need no session (login/register/reset/pairing).

final class AuthApiProvider
    extends $FunctionalProvider<AuthApi, AuthApi, AuthApi>
    with $Provider<AuthApi> {
  /// Contract endpoints that need no session (login/register/reset/pairing).
  AuthApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authApiHash();

  @$internal
  @override
  $ProviderElement<AuthApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthApi create(Ref ref) {
    return authApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthApi>(value),
    );
  }
}

String _$authApiHash() => r'b6faea06b4ee2a17d7bd9d7bafe51bbefdc6f7d4';

/// Mac-to-iPhone pairing contract (Doc 07 §3.2, §6.1-39).

@ProviderFor(devicesApi)
final devicesApiProvider = DevicesApiProvider._();

/// Mac-to-iPhone pairing contract (Doc 07 §3.2, §6.1-39).

final class DevicesApiProvider
    extends $FunctionalProvider<DevicesApi, DevicesApi, DevicesApi>
    with $Provider<DevicesApi> {
  /// Mac-to-iPhone pairing contract (Doc 07 §3.2, §6.1-39).
  DevicesApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'devicesApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$devicesApiHash();

  @$internal
  @override
  $ProviderElement<DevicesApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DevicesApi create(Ref ref) {
    return devicesApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DevicesApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DevicesApi>(value),
    );
  }
}

String _$devicesApiHash() => r'a25ece960151cccab27af9f8a03315e73e212e59';

/// Dio transport carrying the Keychain JWT and rotating it on 401.

@ProviderFor(dio)
final dioProvider = DioProvider._();

/// Dio transport carrying the Keychain JWT and rotating it on 401.

final class DioProvider extends $FunctionalProvider<Dio, Dio, Dio>
    with $Provider<Dio> {
  /// Dio transport carrying the Keychain JWT and rotating it on 401.
  DioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return dio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$dioHash() => r'5b76e36c2d95203ba6d7c325e5868eb5833a148d';

/// Authenticated session profile gateway provider.

@ProviderFor(sessionGateway)
final sessionGatewayProvider = SessionGatewayProvider._();

/// Authenticated session profile gateway provider.

final class SessionGatewayProvider
    extends $FunctionalProvider<SessionGateway, SessionGateway, SessionGateway>
    with $Provider<SessionGateway> {
  /// Authenticated session profile gateway provider.
  SessionGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionGatewayHash();

  @$internal
  @override
  $ProviderElement<SessionGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SessionGateway create(Ref ref) {
    return sessionGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SessionGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SessionGateway>(value),
    );
  }
}

String _$sessionGatewayHash() => r'c6c83caf38acc9c4f5fc0777aa444ade145115e9';

/// Anonymous Dio used only by pre-auth pairing requests.

@ProviderFor(pairRequestGateway)
final pairRequestGatewayProvider = PairRequestGatewayProvider._();

/// Anonymous Dio used only by pre-auth pairing requests.

final class PairRequestGatewayProvider
    extends
        $FunctionalProvider<
          PairRequestGateway,
          PairRequestGateway,
          PairRequestGateway
        >
    with $Provider<PairRequestGateway> {
  /// Anonymous Dio used only by pre-auth pairing requests.
  PairRequestGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pairRequestGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pairRequestGatewayHash();

  @$internal
  @override
  $ProviderElement<PairRequestGateway> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PairRequestGateway create(Ref ref) {
    return pairRequestGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PairRequestGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PairRequestGateway>(value),
    );
  }
}

String _$pairRequestGatewayHash() =>
    r'd5d743a8662080f507a0b254e504219299e75e4c';

/// Authenticated pairing gateway provider.

@ProviderFor(pairingGateway)
final pairingGatewayProvider = PairingGatewayProvider._();

/// Authenticated pairing gateway provider.

final class PairingGatewayProvider
    extends $FunctionalProvider<PairingGateway, PairingGateway, PairingGateway>
    with $Provider<PairingGateway> {
  /// Authenticated pairing gateway provider.
  PairingGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pairingGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pairingGatewayHash();

  @$internal
  @override
  $ProviderElement<PairingGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PairingGateway create(Ref ref) {
    return pairingGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PairingGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PairingGateway>(value),
    );
  }
}

String _$pairingGatewayHash() => r'c99509d2d446c1ca1b1b528c7a550eb442df6398';

/// Authenticated devices registry gateway provider.

@ProviderFor(deviceGateway)
final deviceGatewayProvider = DeviceGatewayProvider._();

/// Authenticated devices registry gateway provider.

final class DeviceGatewayProvider
    extends $FunctionalProvider<DeviceGateway, DeviceGateway, DeviceGateway>
    with $Provider<DeviceGateway> {
  /// Authenticated devices registry gateway provider.
  DeviceGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceGatewayHash();

  @$internal
  @override
  $ProviderElement<DeviceGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeviceGateway create(Ref ref) {
    return deviceGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceGateway>(value),
    );
  }
}

String _$deviceGatewayHash() => r'd53094f2b9adf3fb3f433cb380854ff5e0143156';

/// Authenticated account gateway provider.

@ProviderFor(accountGateway)
final accountGatewayProvider = AccountGatewayProvider._();

/// Authenticated account gateway provider.

final class AccountGatewayProvider
    extends $FunctionalProvider<AccountGateway, AccountGateway, AccountGateway>
    with $Provider<AccountGateway> {
  /// Authenticated account gateway provider.
  AccountGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountGatewayHash();

  @$internal
  @override
  $ProviderElement<AccountGateway> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AccountGateway create(Ref ref) {
    return accountGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountGateway>(value),
    );
  }
}

String _$accountGatewayHash() => r'081c1909da6519c5c4c09bfb4d4b2e3544770615';
