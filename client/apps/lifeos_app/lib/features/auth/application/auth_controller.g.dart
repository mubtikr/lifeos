// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Session state plus the auth use-cases the first-run screens call
/// (Doc 07 §6.1; backend contract shipped by TASK-003).

@ProviderFor(AuthController)
final authControllerProvider = AuthControllerProvider._();

/// Session state plus the auth use-cases the first-run screens call
/// (Doc 07 §6.1; backend contract shipped by TASK-003).
final class AuthControllerProvider
    extends $AsyncNotifierProvider<AuthController, AuthState> {
  /// Session state plus the auth use-cases the first-run screens call
  /// (Doc 07 §6.1; backend contract shipped by TASK-003).
  AuthControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authControllerHash();

  @$internal
  @override
  AuthController create() => AuthController();
}

String _$authControllerHash() => r'73b023de017162ae781a38b84694cc587df58c17';

/// Session state plus the auth use-cases the first-run screens call
/// (Doc 07 §6.1; backend contract shipped by TASK-003).

abstract class _$AuthController extends $AsyncNotifier<AuthState> {
  FutureOr<AuthState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<AuthState>, AuthState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<AuthState>, AuthState>,
              AsyncValue<AuthState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
