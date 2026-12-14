// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'LifeOS';

  @override
  String get todayGreeting => 'Good morning';

  @override
  String get todayHighlight => 'Today\'s Highlight';

  @override
  String get highlightTitle => 'Ship the auth flow';

  @override
  String get enterLaserMode => 'Enter Laser Mode';

  @override
  String get nextUp => 'Next up';

  @override
  String get nothingScheduled =>
      'Nothing scheduled yet — your calendar is clear.';

  @override
  String get planDay => 'Plan today';

  @override
  String get errorTitle => 'Something went wrong.';

  @override
  String get errorMessage => 'We could not load this screen. Try again.';

  @override
  String get retry => 'Retry';

  @override
  String get offlineBanner => 'Offline — showing cached data';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get introTitle => 'Welcome to LifeOS';

  @override
  String get introValueProp => 'Make every day visible, calm, and yours.';

  @override
  String get introGetStarted => 'Get started';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceSystem => 'System';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get authTitle => 'Welcome back';

  @override
  String get authSignUpTitle => 'Create your account';

  @override
  String get authSignInSubtitle => 'Sign in to your calm daily cockpit.';

  @override
  String get authSignUpSubtitle => 'Create your LifeOS account.';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authLogIn => 'Log in';

  @override
  String get authSignUp => 'Sign up';

  @override
  String get authHaveAccount => 'I already have an account';

  @override
  String get authNeedAccount => 'Create a new account';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authPairDevice => 'Pair a Mac';

  @override
  String get authEmailInvalid => 'Enter a valid email address.';

  @override
  String get authPasswordShort => 'Use 8 to 128 characters.';

  @override
  String get authWrongCredentials =>
      'That email and password did not match. Try again.';

  @override
  String get authEmailTaken =>
      'This email is already registered. Log in instead.';

  @override
  String get authInvalidCode =>
      'That code is wrong or has expired. Request a new one.';

  @override
  String get authRateLimited =>
      'Too many attempts. Wait a little, then try again.';

  @override
  String get authNetwork =>
      'You appear to be offline. Check your connection and retry.';

  @override
  String get authErrorTitle => 'We couldn\'t sign you in.';

  @override
  String get authSignUpErrorTitle => 'We couldn\'t create your account.';

  @override
  String get authSignUpInvalid =>
      'Check the email and password, then try again.';

  @override
  String get resetTitle => 'Reset password';

  @override
  String get resetSubtitle => 'We\'ll email you a 6-digit code.';

  @override
  String get resetCodeSent =>
      'Enter the 6-digit code we emailed you and choose a new password.';

  @override
  String get resetCode => '6-digit code';

  @override
  String get resetNewPassword => 'New password';

  @override
  String get resetCodeInvalid => 'Enter exactly 6 digits.';

  @override
  String get resetSendCode => 'Send code';

  @override
  String get resetSubmit => 'Save new password';

  @override
  String get pairingTitle => 'Pair your Mac';

  @override
  String get pairingSubtitle =>
      'Scan this code on your Mac, or type the 6 digits into LifeOS for macOS.';

  @override
  String get pairingHint =>
      'The code is single-use and works for both devices on the same account.';

  @override
  String get pairingErrorTitle => 'We couldn\'t start pairing.';

  @override
  String pairingExpiresIn(int seconds) {
    return 'Expires in ${seconds}s';
  }

  @override
  String get permissionEnable => 'Enable';

  @override
  String get permissionNotNow => 'Not now';

  @override
  String get permissionOpenSettings => 'Open Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsGraceTitle => 'Grace / Sick Mode';

  @override
  String get settingsGraceSubtitle =>
      'Soften blocking friction for a day without losing momentum.';

  @override
  String get settingsBiometricTitle => 'Face ID / Touch ID App Lock';

  @override
  String get settingsBiometricSubtitle =>
      'Require biometrics to open LifeOS on this device.';

  @override
  String get settingsExportTitle => 'Export all data';

  @override
  String get settingsExportSubtitle =>
      'Download a JSON copy of everything in your account.';

  @override
  String settingsExportDone(String path) {
    return 'Export saved to $path';
  }

  @override
  String get settingsExportError => 'We couldn\'t export your data. Try again.';

  @override
  String get settingsDeleteTitle => 'Delete account';

  @override
  String get settingsDeleteSubtitle =>
      'Removes your account and every record it owns.';

  @override
  String get settingsDeleteBody =>
      'This permanently deletes your account and all of your data. This cannot be undone.';

  @override
  String get settingsDeleteConfirm => 'Delete forever';

  @override
  String get settingsDeleteError =>
      'We couldn\'t delete your account. Try again.';

  @override
  String get settingsErrorTitle => 'Something went wrong.';

  @override
  String get settingsPairSubtitle =>
      'Show a QR and 6-digit code to sign in on your Mac.';
}
