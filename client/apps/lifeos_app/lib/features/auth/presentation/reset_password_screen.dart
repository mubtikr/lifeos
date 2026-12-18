import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/l10n/l10n_problem.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/auth_field.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Six-digit email password reset (Doc 07 §6.1-38; backend ships a 15-minute
/// single-use code, 5 attempts/hour).
///
/// Phase 1 asks for the email and sends the code; phase 2 collects the six
/// digits plus the new password. States: Loading shimmer while sending,
/// Empty = email form, Populated = code form, Offline banner, calm Error.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  /// Creates the reset flow.
  const ResetPasswordScreen({this.isOffline = false, super.key});

  /// True when the device has no network.
  final bool isOffline;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  bool _submitting = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _failure = null;
    });
    final failure = await ref
        .read(authControllerProvider.notifier)
        .requestPasswordReset(_email.text.trim());
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _failure = failure;
      _codeSent = failure == null;
    });
  }

  Future<void> _reset() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _failure = null;
    });
    final failure = await ref
        .read(authControllerProvider.notifier)
        .resetPassword(
          email: _email.text.trim(),
          code: _code.text.trim(),
          newPassword: _password.text,
        );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _failure = failure;
    });
    if (failure == null && mounted) {
      context.go('/');
    }
  }

  String _copy(AppLocalizations l10n, AuthFailure failure) => switch (failure) {
    InvalidCode() => l10n.authInvalidCode,
    WrongCredentials() => l10n.authInvalidCode,
    RateLimited() => l10n.authRateLimited,
    NetworkFailure() => l10n.authNetwork,
    ServerRejected(:final detail, :final code, :final fields) =>
      localizedProblemMessage(
        l10n,
        ServerProblem(code: code, detail: detail, fields: fields),
        fallback: l10n.errorMessage,
      ),
    _ => l10n.errorMessage,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.resetTitle)),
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
                _codeSent ? l10n.resetCodeSent : l10n.resetSubtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceMd),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    AuthField(
                      label: l10n.authEmail,
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) =>
                          (value == null || !value.contains('@'))
                          ? l10n.authEmailInvalid
                          : null,
                    ),
                    if (_codeSent) ...[
                      AuthField(
                        label: l10n.resetCode,
                        controller: _code,
                        keyboardType: TextInputType.number,
                        validator: (value) =>
                            (value == null || value.trim().length != 6)
                            ? l10n.resetCodeInvalid
                            : null,
                      ),
                      AuthField(
                        label: l10n.resetNewPassword,
                        controller: _password,
                        obscure: true,
                        validator: (value) =>
                            (value == null || value.length < 8)
                            ? l10n.authPasswordShort
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
              if (_failure != null) ...[
                // No separate Retry (TASK-009 edit 10): the primary CTA below
                // stays enabled and runs the same request.
                CalmErrorView(
                  title: l10n.authErrorTitle,
                  message: _copy(l10n, _failure!),
                ),
                const SizedBox(height: LifeOSTokens.spaceSm),
              ],
              if (_submitting)
                const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget)
              else
                LifeOsButton(
                  label: _codeSent ? l10n.resetSubmit : l10n.resetSendCode,
                  onPressed: _codeSent ? _reset : _sendCode,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
