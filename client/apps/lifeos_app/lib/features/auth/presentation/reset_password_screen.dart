import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/features/auth/l10n/auth_strings.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/auth_field.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Six-digit email password reset (Doc 07 §6.1-38; backend ships a 15-minute
/// single-use code, 5 attempts/hour; T-W1-03).
///
/// Phase 1 asks for the email and sends the code; phase 2 collects the six
/// digits plus the new password, keeps the email visible with a "Change"
/// escape, and offers "Resend code" with a short cooldown. The primary CTA
/// stays in place while busy (disabled + busy label), forms are centered at
/// ~440dp on wide viewports, and every failure is announced and localized.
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
  static const _resendCooldownSeconds = 30;

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _codeFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _codeSent = false;
  bool _submitting = false;
  AuthFailure? _failure;
  Timer? _resendTimer;
  int _resendRemaining = 0;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _codeFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendRemaining = _resendCooldownSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendRemaining -= 1;
        if (_resendRemaining <= 0) {
          _resendRemaining = 0;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _sendCode() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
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
    if (failure == null && mounted) {
      _startResendCooldown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _codeFocus.requestFocus();
      });
    }
  }

  Future<void> _resendCode() async {
    if (_submitting || _resendRemaining > 0) return;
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
    });
    if (failure == null && mounted) {
      _startResendCooldown();
    }
  }

  Future<void> _reset() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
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
      final strings = AuthStrings.of(context);
      final router = GoRouter.maybeOf(context);
      if (router != null && router.canPop()) {
        router.pop(true);
      } else {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(strings.resetSuccess)),
        );
        context.go('/login');
      }
    }
  }

  void _changeEmail() {
    _resendTimer?.cancel();
    setState(() {
      _codeSent = false;
      _failure = null;
      _resendRemaining = 0;
      _code.clear();
      _password.clear();
    });
  }

  String _copy(AuthStrings strings, AuthFailure failure) => switch (failure) {
    InvalidCode() || WrongCredentials() => strings.authInvalidCode,
    RateLimited() => strings.authRateLimited,
    NetworkFailure() => strings.authNetwork,
    UnknownFailure() || PairingExpired() => strings.authGenericError,
    EmailTaken() => strings.authEmailTaken,
    // English keeps the server's RFC 7807 detail; Arabic maps known
    // codes/policies and never surfaces raw server prose.
    ServerRejected(:final detail, :final code) => strings.serverRejected(
      detail: detail,
      code: code,
      signUp: false,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final strings = AuthStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final busyLabel = _codeSent
        ? strings.resetBusySaving
        : strings.resetBusySending;
    return Scaffold(
      appBar: AppBar(title: Text(strings.resetTitle)),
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
                    _codeSent ? strings.resetCodeSent : strings.resetSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: secondary,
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
                          enabled: !_submitting,
                          readOnly: _codeSent,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: _codeSent
                              ? TextInputAction.next
                              : TextInputAction.done,
                          autofillHints: _codeSent
                              ? null
                              : const [AutofillHints.email],
                          onFieldSubmitted: (_) {
                            if (_codeSent) {
                              _codeFocus.requestFocus();
                            } else {
                              _sendCode();
                            }
                          },
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            return email.length < 3 ||
                                    email.length > 254 ||
                                    !email.contains('@')
                                ? strings.authEmailInvalid
                                : null;
                          },
                        ),
                        if (_codeSent) ...[
                          AuthField(
                            label: strings.resetCode,
                            controller: _code,
                            focusNode: _codeFocus,
                            enabled: !_submitting,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            onFieldSubmitted: (_) =>
                                _passwordFocus.requestFocus(),
                            validator: (value) {
                              final code = value?.trim() ?? '';
                              return !RegExp(r'^\d{6}$').hasMatch(code)
                                  ? strings.resetCodeInvalid
                                  : null;
                            },
                          ),
                          AuthField(
                            label: strings.resetNewPassword,
                            controller: _password,
                            focusNode: _passwordFocus,
                            enabled: !_submitting,
                            obscure: true,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.newPassword],
                            onFieldSubmitted: (_) => _reset(),
                            validator: (value) {
                              final length = value?.length ?? 0;
                              return length < 8 || length > 128
                                  ? strings.authPasswordShort
                                  : null;
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_failure != null) ...[
                    Semantics(
                      liveRegion: true,
                      child: CalmErrorView(
                        title: strings.authErrorTitle,
                        message: _copy(strings, _failure!),
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                  ],
                  // Primary CTA stays in place while busy (disabled + busy
                  // label) so the layout never jumps.
                  LifeOsButton(
                    label: _submitting
                        ? busyLabel
                        : (_codeSent
                              ? strings.resetSubmit
                              : strings.resetSendCode),
                    onPressed: _submitting
                        ? null
                        : (_codeSent ? _reset : _sendCode),
                  ),
                  if (_codeSent) ...[
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    LifeOsTextButton(
                      label: _resendRemaining > 0
                          ? strings.resetResendIn(_resendRemaining)
                          : strings.resetResend,
                      onPressed: _submitting || _resendRemaining > 0
                          ? null
                          : _resendCode,
                    ),
                    LifeOsTextButton(
                      label: strings.resetChangeEmail,
                      onPressed: _submitting ? null : _changeEmail,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
