import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/l10n/auth_strings.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/auth_field.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// First-party Email + Password login and sign-up (Doc 07 §6.1-38,
/// Argon2id + rotating JWT on the TASK-003 backend; T-W1-03).
///
/// Five states (Doc 01 §8-3): Loading = session-check shimmer;
/// Empty = fresh form; Populated = filled form; Offline = cached-mode banner;
/// Error = calm inline failure announced to assistive tech (never a raw HTTP
/// code, and never raw English server prose in Arabic).
///
/// Forms are a centered ~440dp column on tablets/desktop, keep the primary CTA
/// in place while busy (disabled with a busy label), submit from the keyboard
/// and autofill correctly, hide "Forgot password?" in sign-up, and offer a
/// quiet phone-only "Pair a Mac" intent that preserves `/pair` after sign-in.
class LoginScreen extends ConsumerStatefulWidget {
  /// Creates the login/sign-up screen.
  const LoginScreen({this.isOffline = false, super.key});

  /// True when the device has no network; shows the offline banner.
  final bool isOffline;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _signUp = false;
  bool _submitting = false;
  bool _pairIntent = false;
  String? _notice;
  AuthFailure? _failure;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _failure = null;
      _notice = null;
    });
    final controller = ref.read(authControllerProvider.notifier);
    final failure = _signUp
        ? await controller.signUp(_email.text.trim(), _password.text)
        : await controller.login(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _failure = failure;
    });
    if (failure == null && mounted) {
      final caps = ref.read(platformCapabilitiesProvider);
      if (_pairIntent && caps.canScanPairingQr) {
        context.go('/pair');
      } else {
        context.go('/');
      }
    }
  }

  String _failureCopy(AuthStrings strings, AuthFailure failure) =>
      switch (failure) {
        WrongCredentials() => strings.authWrongCredentials,
        EmailTaken() => strings.authEmailTaken,
        InvalidCode() => strings.authInvalidCode,
        RateLimited() => strings.authRateLimited,
        NetworkFailure() => strings.authNetwork,
        UnknownFailure() || PairingExpired() => strings.authGenericError,
        // The server's stable code + structured fields win over raw detail
        // (TASK-007 detail remains the legacy fallback when no fields exist).
        ServerRejected(:final detail, :final code, :final fields) =>
          strings.serverRejected(
            detail: detail,
            code: code,
            signUp: _signUp,
            fields: fields,
          ),
      };

  Future<void> _openReset(AuthStrings strings) async {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final changed = await router.push<bool>('/reset');
    if (!mounted) return;
    if (changed ?? false) {
      setState(() => _notice = strings.resetSuccess);
    }
  }

  void _selectPairIntent(AuthStrings strings) {
    setState(() {
      _pairIntent = true;
      _signUp = false;
      _failure = null;
      _notice = strings.pairIntentHint;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AuthStrings.of(context);
    final theme = Theme.of(context);
    final session = ref.watch(authControllerProvider);
    final caps = ref.watch(platformCapabilitiesProvider);
    if (session.isLoading) {
      return const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LoadingShimmer(height: LifeOSTokens.spaceLg),
                SizedBox(height: LifeOSTokens.spaceSm),
                LoadingShimmer(),
                SizedBox(height: LifeOSTokens.spaceSm),
                LoadingShimmer(),
                SizedBox(height: LifeOSTokens.spaceMd),
                LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isOffline) ...[
                    OfflineBanner(message: strings.authNetwork),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                  ],
                  Text(
                    _signUp ? strings.authSignUpTitle : strings.authTitle,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    _signUp
                        ? strings.authSignUpSubtitle
                        : strings.authSignInSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceMd),
                  Form(
                    key: _formKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                      children: [
                        AuthField(
                          label: strings.authEmail,
                          controller: _email,
                          focusNode: _emailFocus,
                          enabled: !_submitting,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          onFieldSubmitted: (_) =>
                              _passwordFocus.requestFocus(),
                          // Parity with the backend policy
                          // (`validate_credentials`): trimmed 3-254 chars
                          // containing '@' (TASK-007 context 3).
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            return email.length < 3 ||
                                    email.length > 254 ||
                                    !email.contains('@')
                                ? strings.authEmailInvalid
                                : null;
                          },
                        ),
                        AuthField(
                          label: strings.authPassword,
                          controller: _password,
                          focusNode: _passwordFocus,
                          enabled: !_submitting,
                          obscure: true,
                          textInputAction: TextInputAction.done,
                          autofillHints: _signUp
                              ? const [AutofillHints.newPassword]
                              : const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          // Same 8-128 length policy the server enforces
                          // (Doc 06 §2.4, service.rs validate_credentials).
                          validator: (value) {
                            final length = value?.length ?? 0;
                            return length < 8 || length > 128
                                ? strings.authPasswordShort
                                : null;
                          },
                        ),
                      ],
                    ),
                  ),
                  if (_failure != null) ...[
                    // TASK-009 edit 10: no separate Retry control — the inline
                    // message sits next to the primary CTA, which stays enabled
                    // and re-runs the same call (one clear primary action).
                    Semantics(
                      liveRegion: true,
                      child: CalmErrorView(
                        title: _signUp
                            ? strings.authSignUpErrorTitle
                            : strings.authErrorTitle,
                        message: _failureCopy(strings, _failure!),
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                  ],
                  if (_notice != null && _failure == null) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _notice!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: LifeOsTheme.secondaryText(theme.brightness),
                        ),
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                  ],
                  // The CTA stays in place while busy (disabled + busy label)
                  // so the layout never jumps; exactly one LifeOsButton.
                  LifeOsButton(
                    label: _submitting
                        ? (_signUp ? strings.busySignUp : strings.busySignIn)
                        : (_signUp ? strings.authSignUp : strings.authLogIn),
                    onPressed: _submitting ? null : _submit,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  LifeOsTextButton(
                    label: _signUp
                        ? strings.authHaveAccount
                        : strings.authNeedAccount,
                    onPressed: _submitting
                        ? null
                        : () => setState(() {
                            _signUp = !_signUp;
                            // A stale failure/notice must never render under
                            // the other mode's header (TASK-007 AC 4).
                            _failure = null;
                            _notice = null;
                          }),
                  ),
                  if (!_signUp)
                    LifeOsTextButton(
                      label: strings.authForgotPassword,
                      onPressed: _submitting ? null : () => _openReset(strings),
                    ),
                  if (!_signUp && caps.canScanPairingQr)
                    LifeOsTextButton(
                      label: strings.authPairDevice,
                      onPressed: _submitting
                          ? null
                          : () => _selectPairIntent(strings),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
