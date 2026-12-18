/// Feature-local bilingual copy for the Chapter-1 Auth surfaces (T-W1-03,
/// T-P6-04): FirstRun, Login, Reset, Mac pairing sign-in, Scanner,
/// PairingConfirm and the permission pre-prompt/recovery widgets.
///
/// Compatibility wrapper: call sites keep using [AuthStrings.of]; the strings
/// themselves live in `lib/l10n/app_en.arb` / `app_ar.arb` and are resolved
/// with `lookupAppLocalizations` so no `AppLocalizations` delegate is required
/// above the widget.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/core/l10n/l10n_problem.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact auth copy in both supported languages.
class AuthStrings {
  const AuthStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory AuthStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return AuthStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  // -------------------------------------------------------------- First run

  /// Intro title.
  String get firstRunTitle => _l10n.introTitle;

  /// Intro value proposition.
  String get firstRunValueProp => _l10n.introValueProp;

  /// Intro primary CTA.
  String get firstRunGetStarted => _l10n.introGetStarted;

  /// Intro settings-load error title.
  String get firstRunErrorTitle => _l10n.errorTitle;

  /// Intro settings-load error body.
  String get firstRunErrorBody => _l10n.firstRunErrorBody;

  // ----------------------------------------------------------------- Login

  /// Sign-in heading.
  String get authTitle => _l10n.authTitle;

  /// Sign-up heading.
  String get authSignUpTitle => _l10n.authSignUpTitle;

  /// Sign-in subtitle.
  String get authSignInSubtitle => _l10n.authSignInSubtitle;

  /// Sign-up subtitle.
  String get authSignUpSubtitle => _l10n.authSignUpSubtitle;

  /// Email field label.
  String get authEmail => _l10n.authEmail;

  /// Password field label.
  String get authPassword => _l10n.authPassword;

  /// Sign-in CTA.
  String get authLogIn => _l10n.authLogIn;

  /// Sign-up CTA.
  String get authSignUp => _l10n.authSignUp;

  /// Mode toggle when in sign-up mode.
  String get authHaveAccount => _l10n.authHaveAccount;

  /// Mode toggle when in sign-in mode.
  String get authNeedAccount => _l10n.authNeedAccount;

  /// Forgot password link (sign-in mode only).
  String get authForgotPassword => _l10n.authForgotPassword;

  /// Quiet Pair-a-Mac entry on phone login.
  String get authPairDevice => _l10n.authPairDevice;

  /// Inline hint shown after tapping "Pair a Mac".
  String get pairIntentHint => _l10n.pairIntentHint;

  /// Busy label while signing in.
  String get busySignIn => _l10n.busySignIn;

  /// Busy label while creating an account.
  String get busySignUp => _l10n.busySignUp;

  /// Email validation error.
  String get authEmailInvalid => _l10n.authEmailInvalid;

  /// Password length validation error.
  String get authPasswordShort => _l10n.authPasswordShort;

  /// Wrong credentials copy.
  String get authWrongCredentials => _l10n.authWrongCredentials;

  /// Email already registered copy.
  String get authEmailTaken => _l10n.authEmailTaken;

  /// Invalid/expired code copy.
  String get authInvalidCode => _l10n.authInvalidCode;

  /// Rate limited copy.
  String get authRateLimited => _l10n.authRateLimited;

  /// Offline copy.
  String get authNetwork => _l10n.authNetwork;

  /// Sign-in failure title.
  String get authErrorTitle => _l10n.authErrorTitle;

  /// Sign-up failure title.
  String get authSignUpErrorTitle => _l10n.authSignUpErrorTitle;

  /// Calm generic sign-up rejection fallback.
  String get authSignUpInvalid => _l10n.authSignUpInvalid;

  /// Generic failure copy.
  String get authGenericError => _l10n.authGenericError;

  /// Localizes a server `ServerRejected` failure using stable codes and
  /// structured fields, keeping the TASK-007 verbatim detail fallback for
  /// English and never leaking raw English prose in Arabic.
  String serverRejected({
    required String? detail,
    required bool signUp,
    String? code,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    final fallback = signUp
        ? _l10n.authSignUpInvalid
        : _l10n.authWrongCredentials;
    final message = localizedProblemMessage(
      _l10n,
      ServerProblem(code: code, detail: detail, fields: fields),
      fallback: fallback,
    );
    if (!isArabic || (detail != null && message != detail)) return message;
    final normalized = '${code ?? ''} ${detail ?? ''}'.toLowerCase();
    if (normalized.contains('password')) return _l10n.authPasswordShort;
    if (normalized.contains('email_taken')) return _l10n.authEmailTaken;
    if (normalized.contains('email')) return _l10n.authEmailInvalid;
    if (normalized.contains('invalid_credentials') ||
        normalized.contains('credential')) {
      return _l10n.authWrongCredentials;
    }
    if (normalized.contains('invalid_code') || normalized.contains('expired')) {
      return _l10n.authInvalidCode;
    }
    if (normalized.contains('rate_limit')) return _l10n.authRateLimited;
    return fallback;
  }

  // ----------------------------------------------------------------- Reset

  /// Reset screen title.
  String get resetTitle => _l10n.resetTitle;

  /// Reset phase-1 subtitle.
  String get resetSubtitle => _l10n.resetSubtitle;

  /// Reset phase-2 subtitle.
  String get resetCodeSent => _l10n.resetCodeSent;

  /// Code field label.
  String get resetCode => _l10n.resetCode;

  /// New password field label.
  String get resetNewPassword => _l10n.resetNewPassword;

  /// Code validation error.
  String get resetCodeInvalid => _l10n.resetCodeInvalid;

  /// Phase-1 CTA.
  String get resetSendCode => _l10n.resetSendCode;

  /// Phase-2 CTA.
  String get resetSubmit => _l10n.resetSubmit;

  /// Resend action.
  String get resetResend => _l10n.resetResend;

  /// Resend cooldown label.
  String resetResendIn(int seconds) => _l10n.resetResendIn(seconds);

  /// Change email link in phase 2.
  String get resetChangeEmail => _l10n.resetChangeEmail;

  /// Busy label while requesting a code.
  String get resetBusySending => _l10n.resetBusySending;

  /// Busy label while saving the new password.
  String get resetBusySaving => _l10n.resetBusySaving;

  /// Confirmation shown back on Login after a successful reset.
  String get resetSuccess => _l10n.resetSuccess;

  // -------------------------------------------------------- Permissions

  /// Permission pre-prompt primary action.
  String get permissionEnable => _l10n.permissionEnable;

  /// Permission pre-prompt defer action.
  String get permissionNotNow => _l10n.permissionNotNow;

  /// Open OS settings action.
  String get permissionOpenSettings => _l10n.permissionOpenSettings;

  // --------------------------------------------------------- Mac sign-in

  /// Mac sign-in heading.
  String get macSignInTitle => _l10n.macSignInTitle;

  /// Mac sign-in instructions.
  String get macSignInSubtitle => _l10n.macSignInSubtitle;

  /// New code CTA.
  String get macSignInNewCode => _l10n.macSignInNewCode;

  /// Offline copy.
  String get macSignInOffline => _l10n.macSignInOffline;

  /// Mac pairing error title.
  String get macSignInErrorTitle => _l10n.macSignInErrorTitle;

  /// Mac pairing error body.
  String get macSignInErrorMessage => _l10n.macSignInErrorMessage;

  /// Connected status.
  String macSignInConnected(String deviceName) =>
      _l10n.macSignInConnected(deviceName);

  /// Expired copy.
  String get macSignInExpired => _l10n.macSignInExpired;

  /// Expiring countdown with Arabic plural forms.
  String pairingExpiresIn(int seconds) => _l10n.pairingExpiresIn(seconds);

  /// Help line for users without a phone at hand.
  String get macSignInHelp => _l10n.macSignInHelp;

  /// QR code accessibility label.
  String get macSignInQrLabel => _l10n.macSignInQrLabel;

  /// Expired QR placeholder label.
  String get macSignInExpiredPlaceholder => _l10n.macSignInExpiredPlaceholder;

  // ------------------------------------------------------------- Scanner

  /// Generic retry action label.
  String get retry => _l10n.retry;

  /// App bar title.
  String get pairingTitle => _l10n.pairingTitle;

  /// Live scanner guidance.
  String get scannerHint => _l10n.scannerHint;

  /// Camera starting caption.
  String get scannerStarting => _l10n.scannerStarting;

  /// Camera permission title.
  String get scannerPermissionTitle => _l10n.scannerPermissionTitle;

  /// Camera permission explanation.
  String get scannerPermissionMessage => _l10n.scannerPermissionMessage;

  /// Expired/used QR title.
  String get scannerInvalidTitle => _l10n.scannerInvalidTitle;

  /// Expired/used QR guidance.
  String get scannerInvalidMessage => _l10n.scannerInvalidMessage;

  /// Wrong server title.
  String get scannerWrongServerTitle => _l10n.scannerWrongServerTitle;

  /// Wrong server guidance.
  String get scannerWrongServerMessage => _l10n.scannerWrongServerMessage;

  /// Offline during confirm.
  String get scannerOffline => _l10n.scannerOffline;

  /// Retry label for expired/wrong-server codes.
  String get scannerRetryAnother => _l10n.scannerRetryAnother;

  /// Retry label for network/generic failures.
  String get scannerRetry => _l10n.retry;

  /// Confirm error title.
  String get pairingFailedTitle => _l10n.pairingFailedTitle;

  /// Confirm error body.
  String get pairingFailedMessage => _l10n.pairingFailedMessage;

  /// Paired success title.
  String get pairingConnectedTitle => _l10n.pairingConnectedTitle;

  /// Paired success body.
  String pairingConnectedBody(String deviceName) =>
      _l10n.pairingConnectedBody(deviceName);

  /// Done button on the paired state.
  String get pairingDone => _l10n.pairingDone;

  // ------------------------------------------------------ Pairing confirm

  /// Confirm sheet title.
  String get confirmPairingTitle => _l10n.confirmPairingTitle;

  /// Confirm sheet consequence sentence.
  String confirmPairingBody(String deviceName) =>
      _l10n.confirmPairingBody(deviceName);

  /// Signed-in account line.
  String confirmPairingAccount(String email) =>
      _l10n.confirmPairingAccount(email);

  /// Anti-phishing warning.
  String get confirmPairingWarning => _l10n.confirmPairingWarning;

  /// Confirm CTA.
  String get confirmPairingConfirm => _l10n.confirmPairingConfirm;

  /// Cancel action.
  String get confirmPairingCancel => _l10n.confirmPairingCancel;

  /// Busy confirm label.
  String get confirmPairingBusy => _l10n.confirmPairingBusy;
}
