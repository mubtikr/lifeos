import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/l10n/l10n_problem.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/auth_field.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// First-party Email + Password login and sign-up (Doc 07 §6.1-38,
/// Argon2id + rotating JWT on the TASK-003 backend).
///
/// Five states (Doc 01 §8-3): Loading = session-check shimmer;
/// Empty = fresh form; Populated = filled form; Offline = cached-mode banner;
/// Error = calm inline failure with retry (never a raw HTTP code).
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
  bool _signUp = false;
  bool _submitting = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _failure = null;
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
      context.go('/');
    }
  }

  String _failureCopy(AppLocalizations l10n, AuthFailure failure) =>
      switch (failure) {
        WrongCredentials() => l10n.authWrongCredentials,
        EmailTaken() => l10n.authEmailTaken,
        InvalidCode() => l10n.authInvalidCode,
        RateLimited() => l10n.authRateLimited,
        NetworkFailure() => l10n.authNetwork,
        UnknownFailure() || PairingExpired() => l10n.errorMessage,
        // The server's stable code + structured fields win over raw detail
        // (TASK-007 detail remains the legacy fallback when no fields exist).
        ServerRejected(:final detail, :final code, :final fields) =>
          localizedProblemMessage(
            l10n,
            ServerProblem(code: code, detail: detail, fields: fields),
            fallback: _signUp
                ? l10n.authSignUpInvalid
                : l10n.authWrongCredentials,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final session = ref.watch(authControllerProvider);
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.isOffline) ...[
                OfflineBanner(message: l10n.offlineBanner),
                const SizedBox(height: LifeOSTokens.spaceSm),
              ],
              Text(
                _signUp ? l10n.authSignUpTitle : l10n.authTitle,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                _signUp ? l10n.authSignUpSubtitle : l10n.authSignInSubtitle,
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
                      label: l10n.authEmail,
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      // Parity with the backend policy
                      // (`validate_credentials`): trimmed 3-254 chars
                      // containing '@' (TASK-007 context 3).
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        return email.length < 3 ||
                                email.length > 254 ||
                                !email.contains('@')
                            ? l10n.authEmailInvalid
                            : null;
                      },
                    ),
                    AuthField(
                      label: l10n.authPassword,
                      controller: _password,
                      obscure: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      // Same 8-128 length policy the server enforces
                      // (Doc 06 §2.4, service.rs validate_credentials).
                      validator: (value) {
                        final length = value?.length ?? 0;
                        return length < 8 || length > 128
                            ? l10n.authPasswordShort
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
                CalmErrorView(
                  title: _signUp
                      ? l10n.authSignUpErrorTitle
                      : l10n.authErrorTitle,
                  message: _failureCopy(l10n, _failure!),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
              ],
              if (_submitting)
                const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget)
              else
                LifeOsButton(
                  label: _signUp ? l10n.authSignUp : l10n.authLogIn,
                  onPressed: _submit,
                ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              LifeOsTextButton(
                label: _signUp ? l10n.authHaveAccount : l10n.authNeedAccount,
                onPressed: () => setState(() {
                  _signUp = !_signUp;
                  // A stale failure must never render under the other mode's
                  // header (TASK-007 AC 4).
                  _failure = null;
                }),
              ),
              LifeOsTextButton(
                label: l10n.authForgotPassword,
                onPressed: () => context.push('/reset'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
