import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'LifeOS'**
  String get appTitle;

  /// No description provided for @todayGreeting.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get todayGreeting;

  /// No description provided for @todayHighlight.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Highlight'**
  String get todayHighlight;

  /// No description provided for @highlightTitle.
  ///
  /// In en, this message translates to:
  /// **'Ship the auth flow'**
  String get highlightTitle;

  /// No description provided for @enterLaserMode.
  ///
  /// In en, this message translates to:
  /// **'Enter Laser Mode'**
  String get enterLaserMode;

  /// No description provided for @nextUp.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get nextUp;

  /// No description provided for @nothingScheduled.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled yet — your calendar is clear.'**
  String get nothingScheduled;

  /// No description provided for @planDay.
  ///
  /// In en, this message translates to:
  /// **'Plan today'**
  String get planDay;

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorTitle;

  /// No description provided for @errorMessage.
  ///
  /// In en, this message translates to:
  /// **'We could not load this screen. Try again.'**
  String get errorMessage;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing cached data'**
  String get offlineBanner;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @introTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to LifeOS'**
  String get introTitle;

  /// No description provided for @introValueProp.
  ///
  /// In en, this message translates to:
  /// **'Make every day visible, calm, and yours.'**
  String get introValueProp;

  /// No description provided for @introGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get introGetStarted;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appearanceSystem;

  /// No description provided for @appearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceDark;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @authTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get authTitle;

  /// No description provided for @authSignUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get authSignUpTitle;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your calm daily cockpit.'**
  String get authSignInSubtitle;

  /// No description provided for @authSignUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your LifeOS account.'**
  String get authSignUpSubtitle;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authLogIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get authLogIn;

  /// No description provided for @authSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get authSignUp;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get authHaveAccount;

  /// No description provided for @authNeedAccount.
  ///
  /// In en, this message translates to:
  /// **'Create a new account'**
  String get authNeedAccount;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authPairDevice.
  ///
  /// In en, this message translates to:
  /// **'Pair a Mac'**
  String get authPairDevice;

  /// No description provided for @authEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get authEmailInvalid;

  /// No description provided for @authPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use 8 to 128 characters.'**
  String get authPasswordShort;

  /// No description provided for @authWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'That email and password did not match. Try again.'**
  String get authWrongCredentials;

  /// No description provided for @authEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered. Log in instead.'**
  String get authEmailTaken;

  /// No description provided for @authInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Request a new one.'**
  String get authInvalidCode;

  /// No description provided for @authRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a little, then try again.'**
  String get authRateLimited;

  /// No description provided for @authNetwork.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline. Check your connection and retry.'**
  String get authNetwork;

  /// No description provided for @authErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t sign you in.'**
  String get authErrorTitle;

  /// No description provided for @authSignUpErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t create your account.'**
  String get authSignUpErrorTitle;

  /// No description provided for @authSignUpInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the email and password, then try again.'**
  String get authSignUpInvalid;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetTitle;

  /// No description provided for @resetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email you a 6-digit code.'**
  String get resetSubtitle;

  /// No description provided for @resetCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code we emailed you and choose a new password.'**
  String get resetCodeSent;

  /// No description provided for @resetCode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get resetCode;

  /// No description provided for @resetNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get resetNewPassword;

  /// No description provided for @resetCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter exactly 6 digits.'**
  String get resetCodeInvalid;

  /// No description provided for @resetSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get resetSendCode;

  /// No description provided for @resetSubmit.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get resetSubmit;

  /// No description provided for @pairingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pair your Mac'**
  String get pairingTitle;

  /// No description provided for @pairingErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t start pairing.'**
  String get pairingErrorTitle;

  /// No description provided for @pairingExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, one {Expires in 1s} other {Expires in {seconds}s}}'**
  String pairingExpiresIn(int seconds);

  /// No description provided for @permissionEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get permissionEnable;

  /// No description provided for @permissionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get permissionNotNow;

  /// No description provided for @permissionOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get permissionOpenSettings;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsGraceTitle.
  ///
  /// In en, this message translates to:
  /// **'Grace / Sick Mode'**
  String get settingsGraceTitle;

  /// No description provided for @settingsGraceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Soften blocking friction for a day without losing momentum.'**
  String get settingsGraceSubtitle;

  /// No description provided for @settingsBiometricTitle.
  ///
  /// In en, this message translates to:
  /// **'Face ID / Touch ID App Lock'**
  String get settingsBiometricTitle;

  /// No description provided for @settingsBiometricSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Require biometrics to open LifeOS on this device.'**
  String get settingsBiometricSubtitle;

  /// No description provided for @settingsExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export all data'**
  String get settingsExportTitle;

  /// No description provided for @settingsExportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download a JSON copy of everything in your account.'**
  String get settingsExportSubtitle;

  /// No description provided for @settingsExportDone.
  ///
  /// In en, this message translates to:
  /// **'Export saved to {path}'**
  String settingsExportDone(String path);

  /// No description provided for @settingsExportError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t export your data. Try again.'**
  String get settingsExportError;

  /// No description provided for @settingsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDeleteTitle;

  /// No description provided for @settingsDeleteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Removes your account and every record it owns.'**
  String get settingsDeleteSubtitle;

  /// No description provided for @settingsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account and all of your data. This cannot be undone.'**
  String get settingsDeleteBody;

  /// No description provided for @settingsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get settingsDeleteConfirm;

  /// No description provided for @settingsDeleteError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t delete your account. Try again.'**
  String get settingsDeleteError;

  /// No description provided for @settingsErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get settingsErrorTitle;

  /// No description provided for @settingsPairSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code shown on your Mac to sign it in.'**
  String get settingsPairSubtitle;

  /// No description provided for @macSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your phone'**
  String get macSignInTitle;

  /// No description provided for @macSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open LifeOS on your phone, tap Pair a Mac, and scan this code.'**
  String get macSignInSubtitle;

  /// No description provided for @macSignInNewCode.
  ///
  /// In en, this message translates to:
  /// **'New code'**
  String get macSignInNewCode;

  /// No description provided for @macSignInOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. The code refreshes automatically when you\'re back online.'**
  String get macSignInOffline;

  /// No description provided for @macSignInErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t start pairing.'**
  String get macSignInErrorTitle;

  /// No description provided for @macSignInErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get macSignInErrorMessage;

  /// No description provided for @macSignInConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to {deviceName}'**
  String macSignInConnected(String deviceName);

  /// No description provided for @scannerHint.
  ///
  /// In en, this message translates to:
  /// **'Point your phone at the QR code on your Mac.'**
  String get scannerHint;

  /// No description provided for @scannerStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting camera…'**
  String get scannerStarting;

  /// No description provided for @scannerPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera access is needed'**
  String get scannerPermissionTitle;

  /// No description provided for @scannerPermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'LifeOS needs camera access to scan the pairing code.'**
  String get scannerPermissionMessage;

  /// No description provided for @scannerInvalidTitle.
  ///
  /// In en, this message translates to:
  /// **'This code expired or was already used.'**
  String get scannerInvalidTitle;

  /// No description provided for @scannerInvalidMessage.
  ///
  /// In en, this message translates to:
  /// **'Ask your Mac to show a new code.'**
  String get scannerInvalidMessage;

  /// No description provided for @scannerWrongServerTitle.
  ///
  /// In en, this message translates to:
  /// **'That code is for a different LifeOS server.'**
  String get scannerWrongServerTitle;

  /// No description provided for @scannerWrongServerMessage.
  ///
  /// In en, this message translates to:
  /// **'Make sure both devices use the same server, then try again.'**
  String get scannerWrongServerMessage;

  /// No description provided for @scannerOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Scanning needs a connection.'**
  String get scannerOffline;

  /// No description provided for @confirmPairingTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in this Mac?'**
  String get confirmPairingTitle;

  /// No description provided for @confirmPairingBody.
  ///
  /// In en, this message translates to:
  /// **'This will sign in \'{deviceName}\' to your LifeOS account.'**
  String confirmPairingBody(String deviceName);

  /// No description provided for @confirmPairingAccount.
  ///
  /// In en, this message translates to:
  /// **'Account: {email}'**
  String confirmPairingAccount(String email);

  /// No description provided for @confirmPairingWarning.
  ///
  /// In en, this message translates to:
  /// **'Only confirm if this is the Mac in front of you.'**
  String get confirmPairingWarning;

  /// No description provided for @confirmPairingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign in Mac'**
  String get confirmPairingConfirm;

  /// No description provided for @confirmPairingCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get confirmPairingCancel;

  /// No description provided for @pairingConnectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Mac connected'**
  String get pairingConnectedTitle;

  /// No description provided for @pairingConnectedBody.
  ///
  /// In en, this message translates to:
  /// **'{deviceName} is now signed in to your LifeOS account.'**
  String pairingConnectedBody(String deviceName);

  /// No description provided for @pairingFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Pairing failed. The code may have expired.'**
  String get pairingFailedMessage;

  /// No description provided for @devicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devicesTitle;

  /// No description provided for @devicesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No devices yet. Pair a Mac to see it here.'**
  String get devicesEmptyMessage;

  /// No description provided for @devicesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your devices.'**
  String get devicesErrorTitle;

  /// No description provided for @devicesRevoked.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get devicesRevoked;

  /// No description provided for @devicesActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get devicesActive;

  /// No description provided for @devicesRevokeAction.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get devicesRevokeAction;

  /// No description provided for @devicesRevokeTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out this device?'**
  String get devicesRevokeTitle;

  /// No description provided for @devicesRevokeBody.
  ///
  /// In en, this message translates to:
  /// **'This will sign \'{deviceName}\' out of your LifeOS account immediately.'**
  String devicesRevokeBody(String deviceName);

  /// No description provided for @devicesRevokedSnack.
  ///
  /// In en, this message translates to:
  /// **'{deviceName} signed out.'**
  String devicesRevokedSnack(String deviceName);

  /// No description provided for @devicesRevokeFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t sign that device out. Try again.'**
  String get devicesRevokeFailed;

  /// No description provided for @devicePlatformMac.
  ///
  /// In en, this message translates to:
  /// **'Mac'**
  String get devicePlatformMac;

  /// No description provided for @devicePlatformIos.
  ///
  /// In en, this message translates to:
  /// **'iPhone / iPad'**
  String get devicePlatformIos;

  /// No description provided for @devicePlatformAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get devicePlatformAndroid;

  /// No description provided for @onboardingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s excavate.'**
  String get onboardingEmptyTitle;

  /// No description provided for @onboardingEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Three quiet stages: your stakes, your reality, your season. You can pause at any point — your answers stay on this device.'**
  String get onboardingEmptyMessage;

  /// No description provided for @onboardingBegin.
  ///
  /// In en, this message translates to:
  /// **'Begin Stage 1'**
  String get onboardingBegin;

  /// No description provided for @onboardingProgress.
  ///
  /// In en, this message translates to:
  /// **'Stage {stage} of 3'**
  String onboardingProgress(int stage);

  /// No description provided for @onboardingStage1Title.
  ///
  /// In en, this message translates to:
  /// **'Stakes & identity'**
  String get onboardingStage1Title;

  /// No description provided for @onboardingStage1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Start with the Tuesday you refuse to live, then the ordinary Tuesday you want.'**
  String get onboardingStage1Subtitle;

  /// No description provided for @onboardingAntiVisionLabel.
  ///
  /// In en, this message translates to:
  /// **'Anti-Vision: the unlived Tuesday'**
  String get onboardingAntiVisionLabel;

  /// No description provided for @onboardingAntiVisionHint.
  ///
  /// In en, this message translates to:
  /// **'Five years from now, if nothing changes — what does that Tuesday look like?'**
  String get onboardingAntiVisionHint;

  /// No description provided for @onboardingVisionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your 3-Year Vision, pillar by pillar'**
  String get onboardingVisionTitle;

  /// No description provided for @onboardingVisionHint.
  ///
  /// In en, this message translates to:
  /// **'Describe an ordinary Tuesday in each pillar.'**
  String get onboardingVisionHint;

  /// No description provided for @onboardingStatementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Identity statements'**
  String get onboardingStatementsTitle;

  /// No description provided for @onboardingStatementHint.
  ///
  /// In en, this message translates to:
  /// **'I am an engineer who ships verified code before consuming feeds'**
  String get onboardingStatementHint;

  /// No description provided for @onboardingAddStatement.
  ///
  /// In en, this message translates to:
  /// **'Add another statement'**
  String get onboardingAddStatement;

  /// No description provided for @onboardingRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get onboardingRemove;

  /// No description provided for @onboardingContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onboardingContinue;

  /// No description provided for @onboardingStage2Title.
  ///
  /// In en, this message translates to:
  /// **'Reality audit'**
  String get onboardingStage2Title;

  /// No description provided for @onboardingStage2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Your week, honestly. This is what makes the plan winnable.'**
  String get onboardingStage2Subtitle;

  /// No description provided for @onboardingSleepHours.
  ///
  /// In en, this message translates to:
  /// **'Sleep (hours/week)'**
  String get onboardingSleepHours;

  /// No description provided for @onboardingJobHours.
  ///
  /// In en, this message translates to:
  /// **'Fixed job (hours/week)'**
  String get onboardingJobHours;

  /// No description provided for @onboardingCommuteHours.
  ///
  /// In en, this message translates to:
  /// **'Commute (hours/week)'**
  String get onboardingCommuteHours;

  /// No description provided for @onboardingBaselineHours.
  ///
  /// In en, this message translates to:
  /// **'Baseline physiology (hours/week)'**
  String get onboardingBaselineHours;

  /// No description provided for @onboardingNonNegotiableHours.
  ///
  /// In en, this message translates to:
  /// **'Non-negotiable anchored hours/week'**
  String get onboardingNonNegotiableHours;

  /// No description provided for @onboardingHealthBaseline.
  ///
  /// In en, this message translates to:
  /// **'Health baseline'**
  String get onboardingHealthBaseline;

  /// No description provided for @onboardingHealthBaselineHint.
  ///
  /// In en, this message translates to:
  /// **'Conditions, injuries, energy notes'**
  String get onboardingHealthBaselineHint;

  /// No description provided for @onboardingFixedJobSchedule.
  ///
  /// In en, this message translates to:
  /// **'Fixed job schedule'**
  String get onboardingFixedJobSchedule;

  /// No description provided for @onboardingFixedJobScheduleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sun–Thu 09:00–18:00'**
  String get onboardingFixedJobScheduleHint;

  /// No description provided for @onboardingNonNegotiablesTitle.
  ///
  /// In en, this message translates to:
  /// **'Non-negotiables'**
  String get onboardingNonNegotiablesTitle;

  /// No description provided for @onboardingNonNegotiablesHint.
  ///
  /// In en, this message translates to:
  /// **'Fajr in jamaa, Friday family lunch…'**
  String get onboardingNonNegotiablesHint;

  /// No description provided for @onboardingChronotypeTitle.
  ///
  /// In en, this message translates to:
  /// **'When is your sharpest deep work?'**
  String get onboardingChronotypeTitle;

  /// No description provided for @onboardingChronotypePostFajr.
  ///
  /// In en, this message translates to:
  /// **'Post-Fajr / morning'**
  String get onboardingChronotypePostFajr;

  /// No description provided for @onboardingChronotypeMidMorning.
  ///
  /// In en, this message translates to:
  /// **'Late morning / midday'**
  String get onboardingChronotypeMidMorning;

  /// No description provided for @onboardingChronotypeEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening, after Isha'**
  String get onboardingChronotypeEvening;

  /// No description provided for @onboardingFloorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly pillar floors'**
  String get onboardingFloorsTitle;

  /// No description provided for @onboardingFloorsHint.
  ///
  /// In en, this message translates to:
  /// **'The minimum each pillar needs so it does not decay.'**
  String get onboardingFloorsHint;

  /// No description provided for @onboardingPillarDeen.
  ///
  /// In en, this message translates to:
  /// **'Deen'**
  String get onboardingPillarDeen;

  /// No description provided for @onboardingPillarBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business & mission'**
  String get onboardingPillarBusiness;

  /// No description provided for @onboardingPillarCareer.
  ///
  /// In en, this message translates to:
  /// **'Career & income'**
  String get onboardingPillarCareer;

  /// No description provided for @onboardingPillarHealth.
  ///
  /// In en, this message translates to:
  /// **'Health & energy'**
  String get onboardingPillarHealth;

  /// No description provided for @onboardingPillarFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get onboardingPillarFinance;

  /// No description provided for @onboardingPillarFamily.
  ///
  /// In en, this message translates to:
  /// **'Family & kinship'**
  String get onboardingPillarFamily;

  /// No description provided for @onboardingPillarGrowth.
  ///
  /// In en, this message translates to:
  /// **'Knowledge & growth'**
  String get onboardingPillarGrowth;

  /// No description provided for @onboardingHoursSuffix.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get onboardingHoursSuffix;

  /// No description provided for @onboardingSaveReality.
  ///
  /// In en, this message translates to:
  /// **'Save my reality'**
  String get onboardingSaveReality;

  /// No description provided for @onboardingStage3Title.
  ///
  /// In en, this message translates to:
  /// **'Active season'**
  String get onboardingStage3Title;

  /// No description provided for @onboardingStage3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'One dominant season, one to three fights, and at most two starter habits.'**
  String get onboardingStage3Subtitle;

  /// No description provided for @onboardingSeasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Name this season'**
  String get onboardingSeasonLabel;

  /// No description provided for @onboardingSeasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Seed Capitalisation Sprint'**
  String get onboardingSeasonHint;

  /// No description provided for @onboardingBossFightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Boss Fights (1–3)'**
  String get onboardingBossFightsTitle;

  /// No description provided for @onboardingBossFightTitle.
  ///
  /// In en, this message translates to:
  /// **'Outcome'**
  String get onboardingBossFightTitle;

  /// No description provided for @onboardingBossFightPillar.
  ///
  /// In en, this message translates to:
  /// **'Pillar'**
  String get onboardingBossFightPillar;

  /// No description provided for @onboardingAddBossFight.
  ///
  /// In en, this message translates to:
  /// **'Add a Boss Fight'**
  String get onboardingAddBossFight;

  /// No description provided for @onboardingStarterHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Starter micro-habits'**
  String get onboardingStarterHabitsTitle;

  /// No description provided for @onboardingStarterHabitTitle.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get onboardingStarterHabitTitle;

  /// No description provided for @onboardingAddStarterHabit.
  ///
  /// In en, this message translates to:
  /// **'Add a starter habit'**
  String get onboardingAddStarterHabit;

  /// No description provided for @onboardingCapacityCap.
  ///
  /// In en, this message translates to:
  /// **'Capacity Cap: two starter habits at most, so your first weeks stay winnable.'**
  String get onboardingCapacityCap;

  /// No description provided for @onboardingFinish.
  ///
  /// In en, this message translates to:
  /// **'Enter my season'**
  String get onboardingFinish;

  /// No description provided for @onboardingDeficitTitle.
  ///
  /// In en, this message translates to:
  /// **'Your week is over-constrained.'**
  String get onboardingDeficitTitle;

  /// No description provided for @onboardingDeficit.
  ///
  /// In en, this message translates to:
  /// **'Your pillars ask for {requested} hours, but your audited week holds {available} free hours — a gap of {deficit} hours. Lower a floor, or retake your reality audit.'**
  String onboardingDeficit(String requested, String available, String deficit);

  /// No description provided for @onboardingNetwork.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline. Your answers are saved on this device; retry when you are connected.'**
  String get onboardingNetwork;

  /// No description provided for @onboardingServerRejected.
  ///
  /// In en, this message translates to:
  /// **'The server could not save this stage. Check the fields and try again.'**
  String get onboardingServerRejected;

  /// No description provided for @onboardingSubmitError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save this stage. Try again.'**
  String get onboardingSubmitError;

  /// No description provided for @onboardingCompleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Your season is saved, but we couldn\'t confirm completion. Try again to finish.'**
  String get onboardingCompleteFailed;

  /// No description provided for @onboardingCompleteRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get onboardingCompleteRetry;

  /// No description provided for @onboardingFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get onboardingFieldRequired;

  /// No description provided for @onboardingHoursInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter hours as a number, e.g. 6.5.'**
  String get onboardingHoursInvalid;

  /// No description provided for @onboardingSeasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Name the season to continue.'**
  String get onboardingSeasonRequired;

  /// No description provided for @onboardingFightTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the outcome a title.'**
  String get onboardingFightTitleRequired;

  /// No description provided for @onboardingOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device. It will sync when you\'re back online.'**
  String get onboardingOffline;

  /// No description provided for @onboardingErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something interrupted us.'**
  String get onboardingErrorTitle;

  /// No description provided for @onboardingLoadError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open your draft. Try again.'**
  String get onboardingLoadError;

  /// No description provided for @onboardingStage1Incomplete.
  ///
  /// In en, this message translates to:
  /// **'Fill the Anti-Vision, all seven pillars, and one statement.'**
  String get onboardingStage1Incomplete;

  /// No description provided for @onboardingHabitCapReached.
  ///
  /// In en, this message translates to:
  /// **'Two starter habits is the cap.'**
  String get onboardingHabitCapReached;

  /// No description provided for @onboardingFightCapReached.
  ///
  /// In en, this message translates to:
  /// **'Three Boss Fights is the cap.'**
  String get onboardingFightCapReached;

  /// No description provided for @horizonTitle.
  ///
  /// In en, this message translates to:
  /// **'Temporal horizon'**
  String get horizonTitle;

  /// No description provided for @horizonEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Light up your horizon.'**
  String get horizonEmptyTitle;

  /// No description provided for @horizonEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Pick your city once — prayer times are then calculated entirely on this device, even fully offline.'**
  String get horizonEmptyMessage;

  /// No description provided for @horizonChooseCity.
  ///
  /// In en, this message translates to:
  /// **'Choose city'**
  String get horizonChooseCity;

  /// No description provided for @horizonCityPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Your city'**
  String get horizonCityPickerTitle;

  /// No description provided for @horizonOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'Computed on this device. No connection needed.'**
  String get horizonOfflineBanner;

  /// No description provided for @horizonErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times could not be calculated.'**
  String get horizonErrorTitle;

  /// No description provided for @horizonErrorPolar.
  ///
  /// In en, this message translates to:
  /// **'The sun does not reach the required twilight angle here today.'**
  String get horizonErrorPolar;

  /// No description provided for @horizonErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something interrupted the calculation.'**
  String get horizonErrorGeneric;

  /// No description provided for @horizonChangeCity.
  ///
  /// In en, this message translates to:
  /// **'Change city'**
  String get horizonChangeCity;

  /// No description provided for @prayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get prayerFajr;

  /// No description provided for @prayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get prayerDhuhr;

  /// No description provided for @prayerJumuah.
  ///
  /// In en, this message translates to:
  /// **'Jumu\'ah'**
  String get prayerJumuah;

  /// No description provided for @prayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get prayerIsha;

  /// No description provided for @prayerSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get prayerSleep;

  /// No description provided for @youAreHere.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get youAreHere;

  /// No description provided for @ramadanSchedule.
  ///
  /// In en, this message translates to:
  /// **'Ramadan schedule'**
  String get ramadanSchedule;

  /// No description provided for @awakeLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} awake left'**
  String awakeLeft(String time);

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabHorizon.
  ///
  /// In en, this message translates to:
  /// **'Horizon'**
  String get tabHorizon;

  /// No description provided for @tabPulse.
  ///
  /// In en, this message translates to:
  /// **'Pulse'**
  String get tabPulse;

  /// No description provided for @tabFutureSelf.
  ///
  /// In en, this message translates to:
  /// **'Future Self'**
  String get tabFutureSelf;

  /// No description provided for @tabReservedMessage.
  ///
  /// In en, this message translates to:
  /// **'This space is reserved — its module ships in a later task.'**
  String get tabReservedMessage;

  /// No description provided for @heroEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Your day is open. Choose one thing worth 60–90 minutes.'**
  String get heroEmptyMessage;

  /// No description provided for @heroPlanToday.
  ///
  /// In en, this message translates to:
  /// **'Plan today'**
  String get heroPlanToday;

  /// No description provided for @heroProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Highlight window'**
  String get heroProgressLabel;

  /// No description provided for @triageBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending triage'**
  String get triageBannerTitle;

  /// No description provided for @pillsTitle.
  ///
  /// In en, this message translates to:
  /// **'Micro-habits & anchors'**
  String get pillsTitle;

  /// No description provided for @todayOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Showing your saved day. It syncs when you\'re back online.'**
  String get todayOfflineNote;

  /// No description provided for @todayErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your day. Try again.'**
  String get todayErrorMessage;

  /// No description provided for @quickCaptureTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick capture'**
  String get quickCaptureTitle;

  /// No description provided for @quickCaptureMemory.
  ///
  /// In en, this message translates to:
  /// **'Add memory moment'**
  String get quickCaptureMemory;

  /// No description provided for @quickCaptureExpense.
  ///
  /// In en, this message translates to:
  /// **'Log expense'**
  String get quickCaptureExpense;

  /// No description provided for @quickCaptureLaser.
  ///
  /// In en, this message translates to:
  /// **'Start laser session'**
  String get quickCaptureLaser;

  /// No description provided for @quickCaptureVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get quickCaptureVoice;

  /// No description provided for @quickCaptureComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Arrives with its module'**
  String get quickCaptureComingSoon;

  /// No description provided for @ritualMorningTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning Highlight'**
  String get ritualMorningTitle;

  /// No description provided for @ritualHighlightQuestion.
  ///
  /// In en, this message translates to:
  /// **'What\'s today\'s Highlight?'**
  String get ritualHighlightQuestion;

  /// No description provided for @ritualHighlightHint.
  ///
  /// In en, this message translates to:
  /// **'One thing, 60–90 minutes.'**
  String get ritualHighlightHint;

  /// No description provided for @ritualCategoryUrgency.
  ///
  /// In en, this message translates to:
  /// **'Urgency'**
  String get ritualCategoryUrgency;

  /// No description provided for @ritualCategoryUrgencyDetail.
  ///
  /// In en, this message translates to:
  /// **'High-consequence debt that can\'t wait'**
  String get ritualCategoryUrgencyDetail;

  /// No description provided for @ritualCategorySatisfaction.
  ///
  /// In en, this message translates to:
  /// **'Satisfaction'**
  String get ritualCategorySatisfaction;

  /// No description provided for @ritualCategorySatisfactionDetail.
  ///
  /// In en, this message translates to:
  /// **'Mission work that compounds'**
  String get ritualCategorySatisfactionDetail;

  /// No description provided for @ritualCategoryJoy.
  ///
  /// In en, this message translates to:
  /// **'Joy'**
  String get ritualCategoryJoy;

  /// No description provided for @ritualCategoryJoyDetail.
  ///
  /// In en, this message translates to:
  /// **'Rest, people, play'**
  String get ritualCategoryJoyDetail;

  /// No description provided for @ritualContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get ritualContinue;

  /// No description provided for @ritualBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get ritualBack;

  /// No description provided for @ritualSlotTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your window'**
  String get ritualSlotTitle;

  /// No description provided for @ritualSlotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'60–90 minutes between prayer anchors'**
  String get ritualSlotSubtitle;

  /// No description provided for @ritualSlotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Prayer times aren\'t ready yet — you can lock without a window.'**
  String get ritualSlotEmpty;

  /// No description provided for @ritualConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock it in'**
  String get ritualConfirmTitle;

  /// No description provided for @ritualLockCta.
  ///
  /// In en, this message translates to:
  /// **'Lock today\'s Highlight'**
  String get ritualLockCta;

  /// No description provided for @ritualLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Highlight is locked.'**
  String get ritualLockedTitle;

  /// No description provided for @ritualOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device. It locks when you\'re back online.'**
  String get ritualOfflineNote;

  /// No description provided for @ritualErrorNote.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t lock this right now. Try again.'**
  String get ritualErrorNote;

  /// No description provided for @eveningTitle.
  ///
  /// In en, this message translates to:
  /// **'Close the day'**
  String get eveningTitle;

  /// No description provided for @eveningOutcomeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Did today\'s Highlight happen?'**
  String get eveningOutcomeQuestion;

  /// No description provided for @eveningOutcomeYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get eveningOutcomeYes;

  /// No description provided for @eveningOutcomePartial.
  ///
  /// In en, this message translates to:
  /// **'Partly'**
  String get eveningOutcomePartial;

  /// No description provided for @eveningOutcomeNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get eveningOutcomeNo;

  /// No description provided for @eveningBlockersTitle.
  ///
  /// In en, this message translates to:
  /// **'What got in the way?'**
  String get eveningBlockersTitle;

  /// No description provided for @blockerLowEnergy.
  ///
  /// In en, this message translates to:
  /// **'Low energy'**
  String get blockerLowEnergy;

  /// No description provided for @blockerUnplannedWork.
  ///
  /// In en, this message translates to:
  /// **'Unplanned work'**
  String get blockerUnplannedWork;

  /// No description provided for @blockerDistraction.
  ///
  /// In en, this message translates to:
  /// **'Distraction'**
  String get blockerDistraction;

  /// No description provided for @eveningFeelingsTitle.
  ///
  /// In en, this message translates to:
  /// **'How did it feel?'**
  String get eveningFeelingsTitle;

  /// No description provided for @eveningEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get eveningEnergy;

  /// No description provided for @eveningFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get eveningFocus;

  /// No description provided for @eveningMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'What is the 1 thing you want to remember today?'**
  String get eveningMemoryTitle;

  /// No description provided for @eveningMemoryHint.
  ///
  /// In en, this message translates to:
  /// **'One sentence is enough.'**
  String get eveningMemoryHint;

  /// No description provided for @eveningPhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photo (optional)'**
  String get eveningPhotoAdd;

  /// No description provided for @eveningPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get eveningPhotoRemove;

  /// No description provided for @eveningPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Photo didn\'t upload — your memory is saved without it.'**
  String get eveningPhotoFailed;

  /// No description provided for @eveningCloseCta.
  ///
  /// In en, this message translates to:
  /// **'Close the day'**
  String get eveningCloseCta;

  /// No description provided for @eveningDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Day closed.'**
  String get eveningDoneTitle;

  /// No description provided for @eveningDoneMessage.
  ///
  /// In en, this message translates to:
  /// **'Your memory joined this week\'s filmstrip.'**
  String get eveningDoneMessage;

  /// No description provided for @eveningConflictNote.
  ///
  /// In en, this message translates to:
  /// **'This day was updated on another device. Showing the latest.'**
  String get eveningConflictNote;

  /// No description provided for @eveningOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device. It syncs when you\'re back online.'**
  String get eveningOfflineNote;

  /// No description provided for @eveningErrorNote.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t close the day. Try again.'**
  String get eveningErrorNote;

  /// No description provided for @filmstripTitle.
  ///
  /// In en, this message translates to:
  /// **'This week in memories'**
  String get filmstripTitle;

  /// No description provided for @filmstripEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No memories yet. Close each day with one sentence — they gather here.'**
  String get filmstripEmptyMessage;

  /// No description provided for @filmstripOffline.
  ///
  /// In en, this message translates to:
  /// **'Showing your saved week.'**
  String get filmstripOffline;

  /// No description provided for @filmstripErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The week didn\'t load.'**
  String get filmstripErrorTitle;

  /// No description provided for @filmstripErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get filmstripErrorMessage;

  /// No description provided for @minuteShort.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get minuteShort;

  /// No description provided for @macSignInExpired.
  ///
  /// In en, this message translates to:
  /// **'This code expired. Tap New code to show a fresh one.'**
  String get macSignInExpired;

  /// No description provided for @pairingDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get pairingDone;

  /// No description provided for @horizonTabEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Horizon is empty'**
  String get horizonTabEmptyTitle;

  /// No description provided for @horizonTabEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Calendar or allow calendar access to see busy blocks, prayer anchors and your Highlight on one timeline.'**
  String get horizonTabEmptyMessage;

  /// No description provided for @horizonConnectCta.
  ///
  /// In en, this message translates to:
  /// **'Connect a calendar'**
  String get horizonConnectCta;

  /// No description provided for @horizonConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect a calendar'**
  String get horizonConnectTitle;

  /// No description provided for @horizonGoogleConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect Google Calendar'**
  String get horizonGoogleConnect;

  /// No description provided for @horizonGoogleConnected.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar connected'**
  String get horizonGoogleConnected;

  /// No description provided for @horizonGoogleNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar not connected'**
  String get horizonGoogleNotConnected;

  /// No description provided for @horizonGoogleConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t start the Google connection. Try again.'**
  String get horizonGoogleConnectFailed;

  /// No description provided for @horizonAppleAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow Apple Calendar'**
  String get horizonAppleAllow;

  /// No description provided for @horizonAppleAllowed.
  ///
  /// In en, this message translates to:
  /// **'Apple Calendar allowed'**
  String get horizonAppleAllowed;

  /// No description provided for @horizonAppleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Apple Calendar is available on iPhone and Mac.'**
  String get horizonAppleUnavailable;

  /// No description provided for @horizonAppleDenied.
  ///
  /// In en, this message translates to:
  /// **'Calendar access is denied. Allow it in Settings to sync events.'**
  String get horizonAppleDenied;

  /// No description provided for @horizonTabErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Horizon couldn\'t load'**
  String get horizonTabErrorTitle;

  /// No description provided for @horizonTabErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach your calendars just now. Your cached plan is safe.'**
  String get horizonTabErrorMessage;

  /// No description provided for @horizonTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s timeline'**
  String get horizonTimelineTitle;

  /// No description provided for @horizonTimelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No blocks on the timeline yet.'**
  String get horizonTimelineEmpty;

  /// No description provided for @horizonPrayerAnchors.
  ///
  /// In en, this message translates to:
  /// **'Prayer anchors'**
  String get horizonPrayerAnchors;

  /// No description provided for @horizonHighlightTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Highlight'**
  String get horizonHighlightTitle;

  /// No description provided for @horizonNoHighlight.
  ///
  /// In en, this message translates to:
  /// **'No Highlight locked yet.'**
  String get horizonNoHighlight;

  /// No description provided for @horizonBusyBlocks.
  ///
  /// In en, this message translates to:
  /// **'Busy blocks'**
  String get horizonBusyBlocks;

  /// No description provided for @horizonNoBusy.
  ///
  /// In en, this message translates to:
  /// **'No busy blocks in this window.'**
  String get horizonNoBusy;

  /// No description provided for @horizonWorkQueue.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get horizonWorkQueue;

  /// No description provided for @horizonPrivateQueue.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get horizonPrivateQueue;

  /// No description provided for @horizonQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'No ClickUp tasks in this queue.'**
  String get horizonQueueEmpty;

  /// No description provided for @horizonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get horizonClose;

  /// No description provided for @horizonBusyBlock.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get horizonBusyBlock;

  /// No description provided for @horizonOwnedEvent.
  ///
  /// In en, this message translates to:
  /// **'LifeOS block'**
  String get horizonOwnedEvent;

  /// No description provided for @horizonExternalEvent.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get horizonExternalEvent;

  /// No description provided for @horizonConnectedPill.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get horizonConnectedPill;

  /// No description provided for @horizonNotConnectedPill.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get horizonNotConnectedPill;

  /// No description provided for @horizonPrayerUnset.
  ///
  /// In en, this message translates to:
  /// **'Choose your city on Today to add prayer anchors.'**
  String get horizonPrayerUnset;

  /// Pulse hub heading.
  ///
  /// In en, this message translates to:
  /// **'Life Modules'**
  String get pulseHubTitle;

  /// Pulse hub supporting line.
  ///
  /// In en, this message translates to:
  /// **'Every module you record into, two taps away.'**
  String get pulseHubSubtitle;

  /// Pulse card title for the Finance module.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get pulseFinanceTitle;

  /// Pulse card subtitle for the Finance module.
  ///
  /// In en, this message translates to:
  /// **'Wallets, cashflow & triage'**
  String get pulseFinanceSubtitle;

  /// Pulse card title for the Health & Habits module.
  ///
  /// In en, this message translates to:
  /// **'Health & Habits'**
  String get pulseHealthTitle;

  /// Pulse card subtitle for the Health & Habits module.
  ///
  /// In en, this message translates to:
  /// **'Habits, readiness & labs'**
  String get pulseHealthSubtitle;

  /// Pulse card title for the Deen & Relations module.
  ///
  /// In en, this message translates to:
  /// **'Deen & Relations'**
  String get pulseDeenTitle;

  /// Pulse card subtitle for the Deen & Relations module.
  ///
  /// In en, this message translates to:
  /// **'Prayer, adhkar & family cadence'**
  String get pulseDeenSubtitle;

  /// Pulse card title for the Knowledge Library module.
  ///
  /// In en, this message translates to:
  /// **'Knowledge Library'**
  String get pulseKnowledgeTitle;

  /// Pulse card subtitle for the Knowledge Library module.
  ///
  /// In en, this message translates to:
  /// **'Owned books, subscriptions & search'**
  String get pulseKnowledgeSubtitle;

  /// Desktop Pulse entry title for the Strategy War Room.
  ///
  /// In en, this message translates to:
  /// **'Strategy War Room'**
  String get pulseWarRoomTitle;

  /// Desktop Pulse entry subtitle for the Strategy War Room.
  ///
  /// In en, this message translates to:
  /// **'Weekly review, goal tree & supervisor'**
  String get pulseWarRoomSubtitle;

  /// Back affordance tooltip for module deep views.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get pulseBack;

  /// Menu bar popover heading.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get menubarTitle;

  /// Menu bar empty state title when no Highlight is locked.
  ///
  /// In en, this message translates to:
  /// **'Plan today\'s Highlight'**
  String get menubarEmptyTitle;

  /// Menu bar empty state guidance.
  ///
  /// In en, this message translates to:
  /// **'Pick one 60–90 minute mission to anchor the day.'**
  String get menubarEmptyMessage;

  /// Menu bar empty state primary action.
  ///
  /// In en, this message translates to:
  /// **'Plan today\'s Highlight'**
  String get menubarEmptyCta;

  /// Label above the Highlight title in the menu bar.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Highlight'**
  String get menubarHighlightLabel;

  /// Active Laser Mode indicator with elapsed minutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =0 {Laser Mode · 0m} one {Laser Mode · 1m} other {Laser Mode · {minutes}m}}'**
  String menubarLaserActive(int minutes);

  /// Idle Laser Mode indicator.
  ///
  /// In en, this message translates to:
  /// **'Laser Mode is off'**
  String get menubarLaserIdle;

  /// Primary action to start a Laser session.
  ///
  /// In en, this message translates to:
  /// **'Start Laser'**
  String get menubarStartLaser;

  /// Primary action to pause an active Laser session.
  ///
  /// In en, this message translates to:
  /// **'Pause Laser'**
  String get menubarPauseLaser;

  /// Focus breakdown heading in the menu bar.
  ///
  /// In en, this message translates to:
  /// **'Focus today'**
  String get menubarBreakdownTitle;

  /// Deep Work focus bucket label.
  ///
  /// In en, this message translates to:
  /// **'Deep Work'**
  String get menubarDeepWork;

  /// Work Maintenance focus bucket label.
  ///
  /// In en, this message translates to:
  /// **'Work Maintenance'**
  String get menubarWorkMaintenance;

  /// Drift focus bucket label.
  ///
  /// In en, this message translates to:
  /// **'Drift'**
  String get menubarDrift;

  /// Minutes value for a focus bucket.
  ///
  /// In en, this message translates to:
  /// **'{value, plural, =0 {0m} one {1m} other {{value}m}}'**
  String menubarMinutes(int value);

  /// Quick capture section heading.
  ///
  /// In en, this message translates to:
  /// **'Quick capture'**
  String get menubarQuickCaptureTitle;

  /// Screen-reader label for the global hotkey hint glyphs.
  ///
  /// In en, this message translates to:
  /// **'Global quick capture shortcut: Command Shift Space'**
  String get menubarHotkeyHintSemantics;

  /// Quick capture row for an expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get menubarCaptureExpense;

  /// Quick capture row for a task.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get menubarCaptureTask;

  /// Quick capture row for an idea.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get menubarCaptureIdea;

  /// Quick capture row for a book quote.
  ///
  /// In en, this message translates to:
  /// **'Book Quote'**
  String get menubarCaptureBookQuote;

  /// Reason shown on quick capture rows whose module has not shipped yet.
  ///
  /// In en, this message translates to:
  /// **'Arrives with its module'**
  String get menubarComingSoon;

  /// Distraction blocker section heading.
  ///
  /// In en, this message translates to:
  /// **'Distraction Blocker'**
  String get menubarBlockerTitle;

  /// Reason shown while macOS shielding is not available yet.
  ///
  /// In en, this message translates to:
  /// **'Arrives with macOS Shielding'**
  String get menubarBlockerReason;

  /// Offline banner copy with the number of buffered sessions.
  ///
  /// In en, this message translates to:
  /// **'{pending, plural, =0 {Offline — buffering locally, 0 sessions pending} one {Offline — buffering locally, 1 session pending} other {Offline — buffering locally, {pending} sessions pending}}'**
  String menubarOfflinePending(int pending);

  /// Offline explanatory line.
  ///
  /// In en, this message translates to:
  /// **'Sessions sync automatically when the network returns.'**
  String get menubarOfflineBody;

  /// Menu bar error state title.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get menubarErrorTitle;

  /// Menu bar error state message.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your focus breakdown.'**
  String get menubarErrorMessage;

  /// Retry action label in the menu bar.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get menubarRetry;

  /// Periodic refresh note in the menu bar.
  ///
  /// In en, this message translates to:
  /// **'Updates every minute'**
  String get menubarRefreshingNote;

  /// Supervisor schedule proposals sheet title.
  ///
  /// In en, this message translates to:
  /// **'Schedule proposals'**
  String get supervisorSheetTitle;

  /// Position indicator for a proposal in the stack.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total}'**
  String supervisorProposalPosition(int index, int total);

  /// Primary approve action that adds the slot to the calendar.
  ///
  /// In en, this message translates to:
  /// **'Approve & Add to Calendar'**
  String get supervisorApproveAndAdd;

  /// Shift-time action label.
  ///
  /// In en, this message translates to:
  /// **'Shift Time'**
  String get supervisorShiftTime;

  /// Compact approve label.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get supervisorApprove;

  /// Compact shift label.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get supervisorShiftShort;

  /// Dismiss action label.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get supervisorDismiss;

  /// Sheet close label.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get supervisorClose;

  /// Calm copy when an approve, shift, or dismiss call fails.
  ///
  /// In en, this message translates to:
  /// **'That action didn’t go through. Try again.'**
  String get supervisorActionFailed;

  /// Loading caption for schedule proposals.
  ///
  /// In en, this message translates to:
  /// **'Loading schedule proposals…'**
  String get supervisorLoadingCaption;

  /// Empty state title for schedule proposals.
  ///
  /// In en, this message translates to:
  /// **'No schedule proposals right now'**
  String get supervisorEmptyTitle;

  /// Empty state guidance for schedule proposals.
  ///
  /// In en, this message translates to:
  /// **'The Supervisor proposes times when your actions need a slot — nothing is waiting on you.'**
  String get supervisorEmptyMessage;

  /// Empty state action to rebalance the day.
  ///
  /// In en, this message translates to:
  /// **'Rebalance my day'**
  String get supervisorRebalanceCta;

  /// Quiet one-tap rebalance action.
  ///
  /// In en, this message translates to:
  /// **'1-tap Rebalance'**
  String get supervisorRebalanceQuick;

  /// Rebalance plan view title.
  ///
  /// In en, this message translates to:
  /// **'Day Rebalance Plan'**
  String get supervisorRebalancePlanTitle;

  /// Copy shown when rebalancing reports nothing to move.
  ///
  /// In en, this message translates to:
  /// **'Nothing to rebalance — today still fits.'**
  String get supervisorRebalanceNone;

  /// Fallback trigger copy when rebalance returns no reason.
  ///
  /// In en, this message translates to:
  /// **'A collision or low energy moved today’s blocks.'**
  String get supervisorRebalanceTriggeredDefault;

  /// Guidance in the rebalance plan view.
  ///
  /// In en, this message translates to:
  /// **'Approve a shifted slot to add it to your calendar.'**
  String get supervisorRebalanceShiftHint;

  /// Failure copy when a rebalance request fails.
  ///
  /// In en, this message translates to:
  /// **'Rebalance couldn’t run right now. Try again.'**
  String get supervisorRebalanceFailed;

  /// Action returning from the plan view to the proposal stack.
  ///
  /// In en, this message translates to:
  /// **'Back to proposals'**
  String get supervisorBackToProposals;

  /// Offline cached proposals banner.
  ///
  /// In en, this message translates to:
  /// **'Showing cached proposals — you’re offline'**
  String get supervisorOfflineBanner;

  /// Schedule proposals error title.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load proposals'**
  String get supervisorErrorTitle;

  /// Schedule proposals error message.
  ///
  /// In en, this message translates to:
  /// **'Your schedule proposals didn’t load. Your calendar is unchanged — try again.'**
  String get supervisorErrorMessage;

  /// Retry label for schedule proposals.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get supervisorRetry;

  /// Summary row in the Today triage banner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {0 schedule proposals to review} one {1 schedule proposal to review} other {{count} schedule proposals to review}}'**
  String supervisorSummary(int count);

  /// Row on an unbound coach card that opens the triage sheet.
  ///
  /// In en, this message translates to:
  /// **'Review in Today'**
  String get supervisorReviewInToday;

  /// War Room inspector queue card title.
  ///
  /// In en, this message translates to:
  /// **'Supervisor Schedule Queue'**
  String get supervisorQueueTitle;

  /// Empty line when no proposal is waiting.
  ///
  /// In en, this message translates to:
  /// **'Queue clear — the Supervisor is quiet.'**
  String get supervisorQueueEmpty;

  /// Heading above proposed-slot chips on the War Room timeline.
  ///
  /// In en, this message translates to:
  /// **'Proposed slots'**
  String get supervisorCanvasProposedLabel;

  /// Semantics label for an approved scheduled chip.
  ///
  /// In en, this message translates to:
  /// **'Added to calendar'**
  String get supervisorCanvasApprovedSemantics;

  /// Semantics label for a pending proposal chip.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get supervisorCanvasPendingSemantics;

  /// Fallback rationale for the deep_creative cognitive profile.
  ///
  /// In en, this message translates to:
  /// **'Chosen in a deep-focus window — your clearest energy of the day.'**
  String get supervisorRationaleDeepCreative;

  /// Fallback rationale for the operational_work cognitive profile.
  ///
  /// In en, this message translates to:
  /// **'Chosen in a steady work window for quick operational tasks.'**
  String get supervisorRationaleOperationalWork;

  /// Fallback rationale for the light_admin cognitive profile.
  ///
  /// In en, this message translates to:
  /// **'Chosen in a light admin window that needs little focus.'**
  String get supervisorRationaleLightAdmin;

  /// Fallback rationale for the physical_errand cognitive profile.
  ///
  /// In en, this message translates to:
  /// **'Chosen in a low-energy afternoon gap — ideal for errands.'**
  String get supervisorRationalePhysicalErrand;

  /// Fallback rationale for the social_relational cognitive profile.
  ///
  /// In en, this message translates to:
  /// **'Chosen in an evening window that fits family and connection.'**
  String get supervisorRationaleSocialRelational;

  /// Default rationale when no profile matches.
  ///
  /// In en, this message translates to:
  /// **'Suggested in your next free focus window.'**
  String get supervisorRationaleFallback;

  /// Localized full-hour duration unit.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =0 {0 hours} one {1 hour} other {{hours} hours}}'**
  String durationHours(int hours);

  /// Localized minute duration unit.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =0 {0 minutes} one {1 minute} other {{minutes} minutes}}'**
  String durationMinutes(int minutes);

  /// Joins formatted hour and minute duration parts.
  ///
  /// In en, this message translates to:
  /// **'{first} {second}'**
  String durationJoin(String first, String second);

  /// Relative or absolute date label.
  ///
  /// In en, this message translates to:
  /// **'{kind, select, today {Today} yesterday {Yesterday} tomorrow {Tomorrow} other {{date}}}'**
  String relativeDate(String kind, String date);

  /// Joins the head of a list with its final item.
  ///
  /// In en, this message translates to:
  /// **'{head} and {last}'**
  String listJoinLast(String head, String last);

  /// Fallback when a structured server problem has no specific localized mapping.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t complete that request. Try again.'**
  String get serverErrorGeneric;

  /// Fallback for invalid_request when no structured field error is available.
  ///
  /// In en, this message translates to:
  /// **'Check the details you entered and try again.'**
  String get serverErrorInvalidRequest;

  /// Window title for the macOS menu bar popover engine.
  ///
  /// In en, this message translates to:
  /// **'LifeOS Focus'**
  String get menubarWindowTitle;

  /// Window title for the macOS drift banner engine.
  ///
  /// In en, this message translates to:
  /// **'LifeOS Drift Interceptor'**
  String get driftBannerWindowTitle;

  /// First-run settings load failure body.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your preferences. Defaults stay active and you can change them later.'**
  String get firstRunErrorBody;

  /// Hint shown after choosing Pair a Mac before sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in first, then scan the code shown on your Mac.'**
  String get pairIntentHint;

  /// Busy label while signing in.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get busySignIn;

  /// Busy label while creating an account.
  ///
  /// In en, this message translates to:
  /// **'Creating account…'**
  String get busySignUp;

  /// Generic auth failure fallback.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get authGenericError;

  /// Resend reset code action.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resetResend;

  /// Reset resend cooldown label.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, one {Resend in 1s} other {Resend in {seconds}s}}'**
  String resetResendIn(int seconds);

  /// Change email action in reset phase two.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get resetChangeEmail;

  /// Busy label while sending the reset code.
  ///
  /// In en, this message translates to:
  /// **'Sending code…'**
  String get resetBusySending;

  /// Busy label while saving the new password.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get resetBusySaving;

  /// Confirmation shown after a successful password reset.
  ///
  /// In en, this message translates to:
  /// **'Password updated. Sign in with your new password.'**
  String get resetSuccess;

  /// Retry action for an expired or wrong-server pairing code.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get scannerRetryAnother;

  /// Title when pairing confirmation fails.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t pair this Mac.'**
  String get pairingFailedTitle;

  /// Mac pairing fallback help text.
  ///
  /// In en, this message translates to:
  /// **'No phone nearby? Sign in on any phone with your email, then choose Pair a Mac.'**
  String get macSignInHelp;

  /// Accessibility label for the pairing QR code.
  ///
  /// In en, this message translates to:
  /// **'Pairing QR code'**
  String get macSignInQrLabel;

  /// Placeholder shown when the pairing QR code is expired.
  ///
  /// In en, this message translates to:
  /// **'QR code expired'**
  String get macSignInExpiredPlaceholder;

  /// Busy label while confirming Mac pairing.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get confirmPairingBusy;

  /// Micro-step position inside the current onboarding stage.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String onboardingStepOf(int step, int total);

  /// Back action on onboarding micro-steps.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBack;

  /// Stage one micro-step one question.
  ///
  /// In en, this message translates to:
  /// **'The Tuesday you refuse to live'**
  String get onboardingStage1Step1Title;

  /// Stage one micro-step one supporting line.
  ///
  /// In en, this message translates to:
  /// **'Five years from now, if nothing changes — picture an ordinary Tuesday.'**
  String get onboardingStage1Step1Hint;

  /// Stage one micro-step two question.
  ///
  /// In en, this message translates to:
  /// **'The Tuesday you want in three years'**
  String get onboardingStage1Step2Title;

  /// Stage one micro-step two supporting line.
  ///
  /// In en, this message translates to:
  /// **'One honest line for each of the seven pillars.'**
  String get onboardingStage1Step2Hint;

  /// Stage one micro-step three question.
  ///
  /// In en, this message translates to:
  /// **'Who are you becoming?'**
  String get onboardingStage1Step3Title;

  /// Stage one micro-step three supporting line.
  ///
  /// In en, this message translates to:
  /// **'Write one identity statement in the present tense.'**
  String get onboardingStage1Step3Hint;

  /// Stage two micro-step one question.
  ///
  /// In en, this message translates to:
  /// **'Where do your week’s hours go?'**
  String get onboardingStage2Step1Title;

  /// Stage two micro-step one supporting line.
  ///
  /// In en, this message translates to:
  /// **'Your honest weekly average, in hours.'**
  String get onboardingStage2Step1Hint;

  /// Stage two micro-step two question.
  ///
  /// In en, this message translates to:
  /// **'Your body and your anchors'**
  String get onboardingStage2Step2Title;

  /// Stage two micro-step two supporting line.
  ///
  /// In en, this message translates to:
  /// **'What your health needs, and what your week will not negotiate.'**
  String get onboardingStage2Step2Hint;

  /// Stage two micro-step three question.
  ///
  /// In en, this message translates to:
  /// **'When is your mind sharpest?'**
  String get onboardingStage2Step3Title;

  /// Stage two micro-step three supporting line.
  ///
  /// In en, this message translates to:
  /// **'Pick the window that protects your deepest work.'**
  String get onboardingStage2Step3Hint;

  /// Stage two micro-step four question.
  ///
  /// In en, this message translates to:
  /// **'The floor each pillar needs'**
  String get onboardingStage2Step4Title;

  /// Stage two micro-step four supporting line.
  ///
  /// In en, this message translates to:
  /// **'Set the weekly minimum so no pillar quietly decays.'**
  String get onboardingStage2Step4Hint;

  /// Stage three micro-step one question.
  ///
  /// In en, this message translates to:
  /// **'Which season are you entering?'**
  String get onboardingStage3Step1Title;

  /// Stage three micro-step one supporting line.
  ///
  /// In en, this message translates to:
  /// **'A word or a short phrase that captures the next chapter.'**
  String get onboardingStage3Step1Hint;

  /// Stage three micro-step two question.
  ///
  /// In en, this message translates to:
  /// **'Your 1–3 Boss Fights'**
  String get onboardingStage3Step2Title;

  /// Stage three micro-step two supporting line.
  ///
  /// In en, this message translates to:
  /// **'One-month outcomes that would make this season a win.'**
  String get onboardingStage3Step2Hint;

  /// Stage three micro-step three question.
  ///
  /// In en, this message translates to:
  /// **'Your first small habits'**
  String get onboardingStage3Step3Title;

  /// Stage three micro-step three supporting line.
  ///
  /// In en, this message translates to:
  /// **'At most two starter habits, so the first weeks stay winnable.'**
  String get onboardingStage3Step3Hint;

  /// Shortcuts wizard route title.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts setup'**
  String get pulseShortcutsTitle;

  /// Shortcuts wizard route subtitle.
  ///
  /// In en, this message translates to:
  /// **'Apple Shortcuts and calendar automations'**
  String get pulseShortcutsSubtitle;

  /// Next prayer status on the Deen module tile.
  ///
  /// In en, this message translates to:
  /// **'Next: {prayer} · {clock}'**
  String pulseNextPrayerStatus(String prayer, String clock);

  /// War Room pending proposals status.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 proposal waiting for you} other {{count} proposals waiting for you}}'**
  String pulsePendingProposals(int count);

  /// Living-tile status dot semantics prefix.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get pulseStatusLabel;

  /// More section heading on the Pulse hub.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get pulseMoreTitle;

  /// Settings utility row title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get pulseMoreSettings;

  /// Settings utility row caption.
  ///
  /// In en, this message translates to:
  /// **'Appearance, language, account & data'**
  String get pulseMoreSettingsSubtitle;

  /// AI Memory utility row title.
  ///
  /// In en, this message translates to:
  /// **'AI Memory'**
  String get pulseMoreMemory;

  /// AI Memory utility row caption.
  ///
  /// In en, this message translates to:
  /// **'Facts LifeOS remembers about you'**
  String get pulseMoreMemorySubtitle;

  /// Devices and pairing utility row title.
  ///
  /// In en, this message translates to:
  /// **'Devices & Pairing'**
  String get pulseMoreDevices;

  /// Devices utility row caption on phones.
  ///
  /// In en, this message translates to:
  /// **'Pair a Mac by scanning a code'**
  String get pulseMoreDevicesScanSubtitle;

  /// Devices utility row caption on desktop.
  ///
  /// In en, this message translates to:
  /// **'Manage paired devices in Settings'**
  String get pulseMoreDevicesManageSubtitle;

  /// Shortcuts utility row caption.
  ///
  /// In en, this message translates to:
  /// **'Siri, Shortcuts and calendar automations'**
  String get pulseMoreShortcutsSubtitle;

  /// Grace and rest mode utility row title.
  ///
  /// In en, this message translates to:
  /// **'Grace / Rest Mode'**
  String get pulseMoreGrace;

  /// Grace utility row caption.
  ///
  /// In en, this message translates to:
  /// **'Manage your rest mode in Settings'**
  String get pulseMoreGraceSubtitle;

  /// Help and about utility row title.
  ///
  /// In en, this message translates to:
  /// **'Help & About'**
  String get pulseMoreHelp;

  /// Help utility row caption.
  ///
  /// In en, this message translates to:
  /// **'App info, version and support'**
  String get pulseMoreHelpSubtitle;

  /// About dialog body.
  ///
  /// In en, this message translates to:
  /// **'A calm daily cockpit for your goals, health, faith and knowledge.'**
  String get pulseAboutBody;

  /// About dialog legal line.
  ///
  /// In en, this message translates to:
  /// **'Private by design. Your data stays yours.'**
  String get pulseAboutLegalese;

  /// Close action in the about dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get pulseClose;

  /// Time-aware morning greeting on Today Home.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get todayHomeGreetingMorning;

  /// Time-aware afternoon greeting on Today Home.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get todayHomeGreetingAfternoon;

  /// Time-aware evening greeting on Today Home.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get todayHomeGreetingEvening;

  /// Hero Highlight card label.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Highlight'**
  String get todayHomeHeroLabel;

  /// Empty Highlight card guidance.
  ///
  /// In en, this message translates to:
  /// **'Your day is open. Choose one thing worth 60–90 minutes.'**
  String get todayHomeHeroEmptyMessage;

  /// Hero primary CTA when no Highlight is locked.
  ///
  /// In en, this message translates to:
  /// **'Plan today'**
  String get todayHomeHeroPlanToday;

  /// Hero primary CTA when a Highlight is locked.
  ///
  /// In en, this message translates to:
  /// **'Enter Laser Mode'**
  String get todayHomeEnterLaserMode;

  /// Hero progress caption.
  ///
  /// In en, this message translates to:
  /// **'Highlight window'**
  String get todayHomeHeroProgressLabel;

  /// Highlight category chip label for urgency.
  ///
  /// In en, this message translates to:
  /// **'Urgency'**
  String get todayHomeCategoryUrgency;

  /// Highlight category chip label for joy.
  ///
  /// In en, this message translates to:
  /// **'Joy'**
  String get todayHomeCategoryJoy;

  /// Highlight category chip label for satisfaction.
  ///
  /// In en, this message translates to:
  /// **'Satisfaction'**
  String get todayHomeCategorySatisfaction;

  /// Quiet secondary CTA opening Evening Shutdown.
  ///
  /// In en, this message translates to:
  /// **'Close the day'**
  String get todayHomeCloseDay;

  /// Next Up section title on Today Home.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get todayHomeNextUp;

  /// Calm empty Next Up copy.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled yet — your calendar is clear.'**
  String get todayHomeNothingScheduled;

  /// Collapsible triage banner header.
  ///
  /// In en, this message translates to:
  /// **'Pending triage'**
  String get todayHomeTriageBannerTitle;

  /// Open full triage action label.
  ///
  /// In en, this message translates to:
  /// **'Review all'**
  String get todayHomeTriageOpenAll;

  /// Card 4 pills heading.
  ///
  /// In en, this message translates to:
  /// **'Micro-habits & anchors'**
  String get todayHomePillsTitle;

  /// Prayer anchor chip semantics.
  ///
  /// In en, this message translates to:
  /// **'{prayer} at {clock}'**
  String todayHomePrayerAnchor(String prayer, String clock);

  /// Offline saved-day banner.
  ///
  /// In en, this message translates to:
  /// **'Showing your saved day. It syncs when you\'re back online.'**
  String get todayHomeOfflineNote;

  /// Today Home error title.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get todayHomeErrorTitle;

  /// Today Home error message.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your day. Try again.'**
  String get todayHomeErrorMessage;

  /// Today Home retry label.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get todayHomeRetry;

  /// Today Home settings tooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get todayHomeSettings;

  /// Quick capture sheet title and FAB tooltip.
  ///
  /// In en, this message translates to:
  /// **'Quick capture'**
  String get todayHomeQuickCaptureTitle;

  /// Quick capture memory action.
  ///
  /// In en, this message translates to:
  /// **'Add memory moment'**
  String get todayHomeQuickCaptureMemory;

  /// Quick capture expense action.
  ///
  /// In en, this message translates to:
  /// **'Log expense'**
  String get todayHomeQuickCaptureExpense;

  /// Quick capture laser session action.
  ///
  /// In en, this message translates to:
  /// **'Start laser session'**
  String get todayHomeQuickCaptureLaser;

  /// Quick capture voice note action.
  ///
  /// In en, this message translates to:
  /// **'Voice note'**
  String get todayHomeQuickCaptureVoice;

  /// Disabled quick capture row subtitle.
  ///
  /// In en, this message translates to:
  /// **'Arrives with its module'**
  String get todayHomeQuickCaptureComingSoon;

  /// Localized Fajr prayer name.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get todayHomePrayerFajr;

  /// Localized Dhuhr prayer name.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get todayHomePrayerDhuhr;

  /// Localized Asr prayer name.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get todayHomePrayerAsr;

  /// Localized Maghrib prayer name.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get todayHomePrayerMaghrib;

  /// Localized Isha prayer name.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get todayHomePrayerIsha;

  /// Heading for ranked alternative slots on a proposal.
  ///
  /// In en, this message translates to:
  /// **'Alternative times'**
  String get supervisorAlternativeSlots;

  /// Accessible hint that a proposed slot conflicts with another event.
  ///
  /// In en, this message translates to:
  /// **'This slot overlaps another event.'**
  String get supervisorConflictNotice;

  /// Shown when no writable calendar is connected.
  ///
  /// In en, this message translates to:
  /// **'No writable calendar is connected yet.'**
  String get supervisorNoCalendarNotice;

  /// CTA opening calendar connector settings.
  ///
  /// In en, this message translates to:
  /// **'Connect a calendar'**
  String get supervisorConnectCalendar;

  /// Confirmation after shifting a proposal.
  ///
  /// In en, this message translates to:
  /// **'Moved to the next best slot.'**
  String get supervisorShiftedToNextSlot;

  /// Shown after an optimistic change is reverted.
  ///
  /// In en, this message translates to:
  /// **'Change reverted — the proposal is back.'**
  String get supervisorChangeReverted;

  /// Accessibility announcement while a proposal action runs.
  ///
  /// In en, this message translates to:
  /// **'Updating the proposal…'**
  String get supervisorActionInFlight;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Strategy War Room'**
  String get warRoomTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'REVIEW'**
  String get warRoomGroupReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'WORK'**
  String get warRoomGroupWork;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'MODULES'**
  String get warRoomGroupModules;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'SYSTEM'**
  String get warRoomGroupSystem;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get warRoomToday;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Weekly War Room'**
  String get warRoomWeeklyWarRoom;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Memory Timeline'**
  String get warRoomMemoryTimeline;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'ClickUp Workspaces'**
  String get warRoomClickupWorkspaces;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Finance Ledger'**
  String get warRoomFinanceLedger;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Health & Habits'**
  String get warRoomHealthHabits;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Knowledge Library'**
  String get warRoomKnowledgeLibrary;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Connectors & Settings'**
  String get warRoomConnectorsSettings;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Grace Mode'**
  String get warRoomGraceMode;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Memory Inspector'**
  String get warRoomMemoryInspector;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get warRoomExportData;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get warRoomDeleteAccount;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Export / Delete Account'**
  String get warRoomExportDeleteAccount;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Collapse navigation'**
  String get warRoomCollapseRail;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Expand navigation'**
  String get warRoomExpandRail;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Collapse inspector'**
  String get warRoomCollapseInspector;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Expand inspector'**
  String get warRoomExpandInspector;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Collapse canvas'**
  String get warRoomCollapseCanvas;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Expand canvas'**
  String get warRoomExpandCanvas;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Commands ⌘K'**
  String get warRoomPaletteTrigger;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Commands Ctrl+K'**
  String get warRoomPaletteTrigger2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Press ⌘K for commands'**
  String get warRoomPaletteHint;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Press Ctrl+K for commands'**
  String get warRoomPaletteHint2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Command Palette'**
  String get warRoomPaletteTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Jump to a section or action…'**
  String get warRoomPaletteSearchHint;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'No matching results. Try another word.'**
  String get warRoomPaletteEmpty;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get warRoomPaletteSections;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get warRoomPaletteActions;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get warRoomPaletteSettings;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get warRoomPaletteRecent;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open Today timeline'**
  String get warRoomActionToday;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open Weekly War Room'**
  String get warRoomActionWeekly;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open Memory Timeline'**
  String get warRoomActionMemory;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open ClickUp Workspaces'**
  String get warRoomActionClickup;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open Finance Ledger'**
  String get warRoomActionFinance;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open Health & Habits'**
  String get warRoomActionHealth;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open Knowledge Library'**
  String get warRoomActionKnowledge;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open Connectors & Settings'**
  String get warRoomActionSettings;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open Memory Inspector'**
  String get warRoomActionMemoryInspector;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Switch to Day grid'**
  String get warRoomActionDayView;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Switch to Week grid'**
  String get warRoomActionWeekView;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Refresh War Room data'**
  String get warRoomActionRefresh;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Run weekly review'**
  String get warRoomActionRunReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Refresh today’s briefing'**
  String get warRoomActionRefreshBriefing;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Toggle inspector'**
  String get warRoomActionToggleInspector;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Toggle navigation rail'**
  String get warRoomActionToggleRail;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Toggle main canvas'**
  String get warRoomActionToggleCanvas;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Review schedule proposals'**
  String get warRoomActionOpenProposals;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open weekly review'**
  String get warRoomActionOpenReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Actual vs planned, hour by hour'**
  String get warRoomDetailDayGrid;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Seven-day telemetry bars in minutes'**
  String get warRoomDetailWeekChart;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Reload the latest dashboard snapshot'**
  String get warRoomDetailRefresh;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Generate the weekly strategy review'**
  String get warRoomDetailRunReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Regenerate today’s AI briefing'**
  String get warRoomDetailRefreshBriefing;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Approve, shift or dismiss proposed slots'**
  String get warRoomDetailOpenProposals;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Latest weekly review and insight cards'**
  String get warRoomDetailOpenReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Collapse or expand the right assistant'**
  String get warRoomDetailToggleInspector;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Collapse or expand the left navigation'**
  String get warRoomDetailToggleRail;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Collapse or expand the center desk'**
  String get warRoomDetailToggleCanvas;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Actual · Mac telemetry'**
  String get warRoomActualHeading;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Actual · Device telemetry'**
  String get warRoomActualHeading2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Planned · Anchors'**
  String get warRoomPlannedHeading;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get warRoomDayView;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get warRoomWeekView;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Actual'**
  String get warRoomLegendActual;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get warRoomLegendPlanned;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get warRoomLegendHighlight;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Prayers'**
  String get warRoomLegendPrayers;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Proposals'**
  String get warRoomLegendProposals;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get warRoomLegendNow;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Prayer anchors'**
  String get warRoomPrayersLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Deep Work'**
  String get warRoomDeepWorkLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Work Maintenance'**
  String get warRoomWorkMaintenanceLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Drift'**
  String get warRoomDriftLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get warRoomOtherLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get warRoomCalendarLayerLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Laser focus active'**
  String get warRoomLaserActive;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Laser focus idle'**
  String get warRoomLaserIdle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get warRoomAllDayLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Proposed'**
  String get warRoomProposedMarkerLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Added to calendar'**
  String get warRoomApprovedMarkerLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get warRoomDismissedMarkerLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'No Highlight or prayer logged for this day.'**
  String get warRoomNothingPlannedForDay;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'No Mac telemetry received for this day.'**
  String get warRoomNoTelemetryForDay;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'No actual blocks recorded for this day.'**
  String get warRoomNoActualBlocksForDay;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for this day.'**
  String get warRoomNoPlannedAnchorsForDay;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Actual: {arg1}'**
  String warRoomTotalActualLabel(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Focused: {arg1}'**
  String warRoomTotalFocusedLabel(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Same as last week'**
  String get warRoomWeekDelta;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'+{arg1} vs last week'**
  String warRoomWeekDelta2(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'−{arg1} vs last week'**
  String warRoomWeekDelta3(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Highlight {arg1}, {arg2}'**
  String warRoomHighlightWindowSemantics(String arg1, String arg2);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Actual block {arg1}, {arg2}, {arg3}'**
  String warRoomActualBlockSemantics(String arg1, String arg2, String arg3);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'{arg1}, {arg2}, {arg3}'**
  String warRoomPrayerAnchorSemantics(String arg1, String arg2, String arg3);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'{arg1}, {arg2}'**
  String warRoomTimelineEntrySemantics(String arg1, String arg2);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'{arg1} · Focused {arg2} · Maintenance {arg3} · Drift {arg4}'**
  String warRoomWeekBarTooltip(
    String arg1,
    String arg2,
    String arg3,
    String arg4,
  );

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'The Strategy War Room begins with your first locked-in Highlight.'**
  String get warRoomEmptyTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Lock today’s Highlight, then follow your actual time beside your planned anchors.'**
  String get warRoomEmptyMessage;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Lock today’s Highlight'**
  String get warRoomEmptyCta;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Your notes will appear here'**
  String get warRoomMemoryEmptyTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Facts you confirm and books you add will appear on this timeline.'**
  String get warRoomMemoryEmptyMessage;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'No ClickUp workspace connected yet'**
  String get warRoomClickupEmptyTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Connect a ClickUp workspace to see its tasks here.'**
  String get warRoomClickupEmptyMessage;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Connect ClickUp'**
  String get warRoomClickupConnectCta;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'The Strategy War Room couldn’t load'**
  String get warRoomErrorTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Try again — your data is safely stored.'**
  String get warRoomErrorMessage;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get warRoomRetry;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Offline — showing the last cached data.'**
  String get warRoomOfflineBanner;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Offline — showing the last cached data. Last synced {arg1}.'**
  String warRoomOfflineBannerWithSync(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get warRoomRefresh;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Last synced {arg1}'**
  String warRoomLastSynced(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get warRoomSyncing;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Widen the window to 1024px or more to open the Strategy War Room.'**
  String get warRoomMinWidthTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'The Strategy War Room is designed for a desktop screen.'**
  String get warRoomMinWidthSubcopy;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'The Strategy War Room is on desktop'**
  String get warRoomDesktopRequiredTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open the Strategy War Room from the desktop app for the full desk.'**
  String get warRoomDesktopRequiredMessage;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Back to Pulse'**
  String get warRoomBackToPulse;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'System 2 Context Assistant'**
  String get warRoomInspectorTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get warRoomInspectorTabAssistant;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get warRoomInspectorTabReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Priority breakdown'**
  String get warRoomPriorityTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Linked books & notes'**
  String get warRoomLinkedNotesTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open library'**
  String get warRoomOpenLibrary;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'+{arg1} more'**
  String warRoomMoreNotes(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Weekly Strategy Review Studio'**
  String get warRoomReviewStudioTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Today’s briefing'**
  String get warRoomBriefingLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Today’s briefing hasn’t been prepared yet.'**
  String get warRoomNoBriefing;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Refresh briefing'**
  String get warRoomRefreshBriefing;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Saved briefing'**
  String get warRoomBriefingCached;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t refresh the briefing. Try again.'**
  String get warRoomBriefingRefreshFailed;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'No linked notes yet.'**
  String get warRoomNoLinkedNotes;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Your weekly review hasn’t started yet — begin your first review.'**
  String get warRoomNoReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Preparing your weekly review…'**
  String get warRoomRunningReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'The weekly review couldn’t be prepared right now. Try again shortly.'**
  String get warRoomReviewFailed;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Weekly review is queued for later'**
  String get warRoomReviewDeferredTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Your quota is busy right now. We’ll keep your place — retry in a little while.'**
  String get warRoomReviewDeferredMessage;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Your quota is busy right now. Try again in about {arg1}.'**
  String warRoomReviewDeferredMessage2(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'{arg1}% of this window’s quota used'**
  String warRoomQuotaUsed(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Retry review'**
  String get warRoomRetryReview;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Week of {arg1}'**
  String warRoomReviewWeek(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Generated {arg1}'**
  String warRoomGeneratedAt(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'The context assistant is waiting for your data'**
  String get warRoomInspectorEmptyTitle;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Your briefing, linked notes and weekly review will appear here.'**
  String get warRoomInspectorEmptyMessage;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get warRoomPrayerName;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get warRoomPrayerName2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get warRoomPrayerName3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get warRoomPrayerName4;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get warRoomPrayerName5;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get warRoomPrayerStatus;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'In congregation'**
  String get warRoomPrayerStatus2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get warRoomPrayerStatus3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Not logged'**
  String get warRoomPrayerStatus4;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get warRoomPrayerStatus5;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get warRoomPrayerStatus6;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Deep work'**
  String get warRoomFocusClassLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get warRoomFocusClassLabel2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Light admin'**
  String get warRoomFocusClassLabel3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Errands'**
  String get warRoomFocusClassLabel4;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get warRoomFocusClassLabel5;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get warRoomClickupWorkspaceTag;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Private project'**
  String get warRoomClickupWorkspaceTag2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get warRoomClickupWorkspaceTag3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get warRoomClickupStatus;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get warRoomClickupStatus2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get warRoomClickupStatus3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get warRoomClickupStatus4;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get warRoomClickupStatus5;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get warRoomClickupGroupPrivate;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Due {arg1}'**
  String warRoomClickupDue(String arg1);

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get warRoomClickupComplete;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get warRoomClickupFocus;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'High priority'**
  String get warRoomClickupPriority;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Medium priority'**
  String get warRoomClickupPriority2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Low priority'**
  String get warRoomClickupPriority3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get warRoomLinkedNoteTypeToken;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get warRoomLinkedNoteTypeToken2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get warRoomLinkedNoteTypeToken3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Fact'**
  String get warRoomLinkedNoteTypeToken4;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get warRoomLinkedNoteTypeToken5;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get warRoomLinkedNoteTypeToken6;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get warRoomLinkedNoteTypeToken7;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get warRoomLinkedNoteTypeToken8;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Career'**
  String get warRoomLinkedNoteTypeToken9;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get warRoomLinkedNoteTypeToken10;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Spiritual'**
  String get warRoomLinkedNoteTypeToken11;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Relationships'**
  String get warRoomLinkedNoteTypeToken12;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Weekly scorecard'**
  String get warRoomReviewCardKind;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Schedule proposal'**
  String get warRoomReviewCardKind2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Integration approval'**
  String get warRoomReviewCardKind3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Acquisition ROI'**
  String get warRoomReviewCardKind4;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Insight card'**
  String get warRoomReviewCardKind5;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get warRoomProposalSourceLabel;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get warRoomProposalSourceLabel2;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Career'**
  String get warRoomProposalSourceLabel3;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get warRoomProposalSourceLabel4;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get warRoomProposalSourceLabel5;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Spiritual'**
  String get warRoomProposalSourceLabel6;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Relationships'**
  String get warRoomProposalSourceLabel7;

  /// Strategy War Room copy (T-P6-09).
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get warRoomProposalSourceLabel8;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
