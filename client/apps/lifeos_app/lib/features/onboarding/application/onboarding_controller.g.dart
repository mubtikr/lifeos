// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The completion store bound to the signed-in session.

@ProviderFor(onboardingCompletionStore)
final onboardingCompletionStoreProvider = OnboardingCompletionStoreProvider._();

/// The completion store bound to the signed-in session.

final class OnboardingCompletionStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<OnboardingCompletionStore>,
          OnboardingCompletionStore,
          FutureOr<OnboardingCompletionStore>
        >
    with
        $FutureModifier<OnboardingCompletionStore>,
        $FutureProvider<OnboardingCompletionStore> {
  /// The completion store bound to the signed-in session.
  OnboardingCompletionStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingCompletionStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingCompletionStoreHash();

  @$internal
  @override
  $FutureProviderElement<OnboardingCompletionStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<OnboardingCompletionStore> create(Ref ref) {
    return onboardingCompletionStore(ref);
  }
}

String _$onboardingCompletionStoreHash() =>
    r'786a99e6ee3fc3deff0111dad718d0ac6923c508';

/// Whether the signed-in user has completed onboarding (router gate).
///
/// The server is the source of truth (TASK-013): a reinstall or a new device
/// signs in with a clean local cache and the account's own completion state
/// decides the landing route, and a second account never inherits a stale
/// flag. The local flag is written through on every successful read and is
/// only the offline fallback when the status request cannot be reached (AC5).
///
/// Watches the session state so it rebuilds after sign-in: the provider is
/// first read before authentication, when the completion key's user id is not
/// known yet.

@ProviderFor(onboardingComplete)
final onboardingCompleteProvider = OnboardingCompleteProvider._();

/// Whether the signed-in user has completed onboarding (router gate).
///
/// The server is the source of truth (TASK-013): a reinstall or a new device
/// signs in with a clean local cache and the account's own completion state
/// decides the landing route, and a second account never inherits a stale
/// flag. The local flag is written through on every successful read and is
/// only the offline fallback when the status request cannot be reached (AC5).
///
/// Watches the session state so it rebuilds after sign-in: the provider is
/// first read before authentication, when the completion key's user id is not
/// known yet.

final class OnboardingCompleteProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Whether the signed-in user has completed onboarding (router gate).
  ///
  /// The server is the source of truth (TASK-013): a reinstall or a new device
  /// signs in with a clean local cache and the account's own completion state
  /// decides the landing route, and a second account never inherits a stale
  /// flag. The local flag is written through on every successful read and is
  /// only the offline fallback when the status request cannot be reached (AC5).
  ///
  /// Watches the session state so it rebuilds after sign-in: the provider is
  /// first read before authentication, when the completion key's user id is not
  /// known yet.
  OnboardingCompleteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingCompleteProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingCompleteHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return onboardingComplete(ref);
  }
}

String _$onboardingCompleteHash() =>
    r'cfa6043bc79e6b54144f9615ab8fea83bf421bad';

/// The per-user draft store over the encrypted Drift cache.

@ProviderFor(onboardingDraftStore)
final onboardingDraftStoreProvider = OnboardingDraftStoreProvider._();

/// The per-user draft store over the encrypted Drift cache.

final class OnboardingDraftStoreProvider
    extends
        $FunctionalProvider<
          AsyncValue<OnboardingDraftStore>,
          OnboardingDraftStore,
          FutureOr<OnboardingDraftStore>
        >
    with
        $FutureModifier<OnboardingDraftStore>,
        $FutureProvider<OnboardingDraftStore> {
  /// The per-user draft store over the encrypted Drift cache.
  OnboardingDraftStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingDraftStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingDraftStoreHash();

  @$internal
  @override
  $FutureProviderElement<OnboardingDraftStore> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<OnboardingDraftStore> create(Ref ref) {
    return onboardingDraftStore(ref);
  }
}

String _$onboardingDraftStoreHash() =>
    r'7b503bcbba2cafa6fa3bc4b9255fa9ee60def987';

/// The authenticated identity gateway.

@ProviderFor(onboardingGateway)
final onboardingGatewayProvider = OnboardingGatewayProvider._();

/// The authenticated identity gateway.

final class OnboardingGatewayProvider
    extends
        $FunctionalProvider<
          OnboardingGateway,
          OnboardingGateway,
          OnboardingGateway
        >
    with $Provider<OnboardingGateway> {
  /// The authenticated identity gateway.
  OnboardingGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingGatewayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingGatewayHash();

  @$internal
  @override
  $ProviderElement<OnboardingGateway> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OnboardingGateway create(Ref ref) {
    return onboardingGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingGateway>(value),
    );
  }
}

String _$onboardingGatewayHash() => r'36ce9260658682cbc6ddf6a1653d945a72d26028';

/// Drives the three-stage wizard: draft autosave (AC2), Stage 2 submission
/// with the Over-Constraint 422 (AC1) and the idempotent completion sync.

@ProviderFor(OnboardingController)
final onboardingControllerProvider = OnboardingControllerProvider._();

/// Drives the three-stage wizard: draft autosave (AC2), Stage 2 submission
/// with the Over-Constraint 422 (AC1) and the idempotent completion sync.
final class OnboardingControllerProvider
    extends $AsyncNotifierProvider<OnboardingController, OnboardingState> {
  /// Drives the three-stage wizard: draft autosave (AC2), Stage 2 submission
  /// with the Over-Constraint 422 (AC1) and the idempotent completion sync.
  OnboardingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingControllerHash();

  @$internal
  @override
  OnboardingController create() => OnboardingController();
}

String _$onboardingControllerHash() =>
    r'3438b3080e7bf03c5c7d1fd734035a2816e85c16';

/// Drives the three-stage wizard: draft autosave (AC2), Stage 2 submission
/// with the Over-Constraint 422 (AC1) and the idempotent completion sync.

abstract class _$OnboardingController extends $AsyncNotifier<OnboardingState> {
  FutureOr<OnboardingState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<OnboardingState>, OnboardingState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<OnboardingState>, OnboardingState>,
              AsyncValue<OnboardingState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
