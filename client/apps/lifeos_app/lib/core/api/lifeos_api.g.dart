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
