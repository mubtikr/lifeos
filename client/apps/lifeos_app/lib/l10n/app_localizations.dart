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

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get financeCopy1;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get financeCopy2;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get financeCopy3;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get financeCopy4;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get financeCopy5;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get financeCopy6;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get financeCopy7;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get financeCopy8;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get financeCopy9;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Loading your money…'**
  String get financeCopy10;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Showing cached data — will sync when online'**
  String get financeCopy11;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Needs category'**
  String get financeCopy12;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get financeCopy13;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get financeCopy14;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get financeCopy15;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Essential Needs'**
  String get financeCopy16;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Business Investment'**
  String get financeCopy17;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Self-Growth'**
  String get financeCopy18;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Charity & Family'**
  String get financeCopy19;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Lifestyle & Wants'**
  String get financeCopy20;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Internal Transfer'**
  String get financeCopy21;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Receivable'**
  String get financeCopy22;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add your first wallet'**
  String get financeCopy23;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add your first wallet to see your money at a glance.'**
  String get financeCopy24;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add wallet'**
  String get financeCopy25;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your finance view'**
  String get financeCopy26;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get financeCopy27;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Wallets'**
  String get financeCopy28;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Total balance'**
  String get financeCopy29;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Each currency is shown separately.'**
  String get financeCopy30;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Log expense'**
  String get financeCopy31;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add income'**
  String get financeCopy32;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get financeCopy33;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get financeCopy34;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Review transactions'**
  String get financeCopy35;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get financeCopy36;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'iOS Shortcuts setup'**
  String get financeCopy37;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get financeCopy38;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Spending categories'**
  String get financeCopy39;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Spending by category: {parts}'**
  String financeCopy40(String parts);

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'No spending in this period yet.'**
  String get financeCopy41;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'This month & runway'**
  String get financeCopy42;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get financeCopy43;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get financeCopy44;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get financeCopy45;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get financeCopy46;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Runway'**
  String get financeCopy47;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'How long your liquid balances cover essential spending at the current monthly pace.'**
  String get financeCopy48;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add a few essential expenses to estimate your runway.'**
  String get financeCopy49;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Recurring bills'**
  String get financeCopy50;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'No bills due in the next 3 days'**
  String get financeCopy51;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get financeCopy52;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Mark paid'**
  String get financeCopy53;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Snooze 1 day'**
  String get financeCopy54;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add bill'**
  String get financeCopy55;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get financeCopy56;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get financeCopy57;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get financeCopy58;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get financeCopy59;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Next due date'**
  String get financeCopy60;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Remind before (hours)'**
  String get financeCopy61;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get financeCopy62;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get financeCopy63;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get financeCopy64;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get financeCopy65;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Wallet (optional)'**
  String get financeCopy66;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Save bill'**
  String get financeCopy67;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that bill. Try again.'**
  String get financeCopy68;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete this bill?'**
  String get financeCopy69;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Upcoming reminders stop and past entries stay in your ledger.'**
  String get financeCopy70;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bill marked paid'**
  String get financeCopy71;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter a title'**
  String get financeCopy72;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter hours between 1 and 168'**
  String get financeCopy73;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bill saved'**
  String get financeCopy74;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bill deleted'**
  String get financeCopy75;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Snoozed by one day'**
  String get financeCopy76;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update that bill. Try again.'**
  String get financeCopy77;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Search merchant, party or note…'**
  String get financeCopy78;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get financeCopy79;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'No matching transactions'**
  String get financeCopy80;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Try another name or clear the search.'**
  String get financeCopy81;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Searching saved transactions on this device'**
  String get financeCopy82;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get financeCopy83;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get financeCopy84;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get financeCopy85;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get financeCopy86;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get financeCopy87;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Loading more…'**
  String get financeCopy88;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get financeCopy89;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get financeCopy90;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add an expense or connect SMS alerts to see it here.'**
  String get financeCopy91;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get financeCopy92;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get financeCopy93;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Ledger'**
  String get financeCopy94;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get financeCopy95;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get financeCopy96;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'All wallets'**
  String get financeCopy97;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Transaction details'**
  String get financeCopy98;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get financeCopy99;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction?'**
  String get financeCopy100;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'The wallet balance will be adjusted. This cannot be undone.'**
  String get financeCopy101;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Transaction updated'**
  String get financeCopy102;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get financeCopy103;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete that transaction. Try again.'**
  String get financeCopy104;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update that transaction. Try again.'**
  String get financeCopy105;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get financeCopy106;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get financeCopy107;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get financeCopy108;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get financeCopy109;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Not specified'**
  String get financeCopy110;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Original message'**
  String get financeCopy111;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Show original message'**
  String get financeCopy112;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Hide original message'**
  String get financeCopy113;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Parser confidence {percent}%'**
  String financeCopy114(String percent);

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get financeCopy115;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Merchant'**
  String get financeCopy116;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Counterparty'**
  String get financeCopy117;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get financeCopy118;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Quick expense'**
  String get financeCopy119;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'e.g. 50 taxi cash'**
  String get financeCopy120;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get financeCopy121;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Save transaction'**
  String get financeCopy122;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that expense. Try again.'**
  String get financeCopy123;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Or describe it in words'**
  String get financeCopy124;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get financeCopy125;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get financeCopy126;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount like 120.50'**
  String get financeCopy127;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Amount must be zero or more'**
  String get financeCopy128;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Amount must be greater than zero'**
  String get financeCopy129;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose a wallet'**
  String get financeCopy130;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose two different wallets'**
  String get financeCopy131;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose two wallets with the same currency'**
  String get financeCopy132;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add a wallet first to record transactions.'**
  String get financeCopy133;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Who was it with?'**
  String get financeCopy134;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Optional note'**
  String get financeCopy135;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get financeCopy136;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'From wallet'**
  String get financeCopy137;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'To wallet'**
  String get financeCopy138;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'This wallet uses a different currency.'**
  String get financeCopy139;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t match a wallet for this capture.'**
  String get financeCopy140;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Check the fields and try again.'**
  String get financeCopy141;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that item anymore.'**
  String get financeCopy142;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Try again.'**
  String get financeCopy143;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'That request was already sent. Refresh and try again.'**
  String get financeCopy144;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t parse that message. Check the text and try again.'**
  String get financeCopy145;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Expense added'**
  String get financeCopy146;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Income added'**
  String get financeCopy147;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Transfer recorded'**
  String get financeCopy148;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo. Try again.'**
  String get financeCopy149;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'New wallet'**
  String get financeCopy150;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit wallet'**
  String get financeCopy151;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Adjust balance'**
  String get financeCopy152;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Wallet name'**
  String get financeCopy153;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter a wallet name'**
  String get financeCopy154;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Keep the name under 80 characters'**
  String get financeCopy155;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Wallet type'**
  String get financeCopy156;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get financeCopy157;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Opening balance (optional)'**
  String get financeCopy158;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount like 2500 or 2500.50'**
  String get financeCopy159;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Opening balance cannot be negative'**
  String get financeCopy160;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Actual balance'**
  String get financeCopy161;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter the balance you actually have'**
  String get financeCopy162;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Adjustment note (optional)'**
  String get financeCopy163;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'We add a balancing entry so your ledger matches reality.'**
  String get financeCopy164;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Save balance'**
  String get financeCopy165;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Balance updated'**
  String get financeCopy166;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete wallet'**
  String get financeCopy167;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete this wallet?'**
  String get financeCopy168;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Transactions stay in history but the wallet disappears from your list.'**
  String get financeCopy169;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'This wallet has transactions, so it cannot be deleted.'**
  String get financeCopy170;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Currency can no longer change after transactions exist.'**
  String get financeCopy171;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get financeCopy172;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get financeCopy173;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Mobile wallet'**
  String get financeCopy174;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Credit card'**
  String get financeCopy175;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Investments'**
  String get financeCopy176;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get financeCopy177;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add that wallet. Try again.'**
  String get financeCopy178;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the wallet. Try again.'**
  String get financeCopy179;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Wallet deleted'**
  String get financeCopy180;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String financeCopy181(String current, String total);

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'No transactions waiting for review'**
  String get financeCopy182;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'When a capture needs your category, it appears here.'**
  String get financeCopy183;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Open Finance'**
  String get financeCopy184;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this transaction'**
  String get financeCopy185;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Showing saved transactions — confirmations will send when online'**
  String get financeCopy186;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Laya suggests'**
  String get financeCopy187;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Spending category'**
  String get financeCopy188;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Merchant / Counterparty'**
  String get financeCopy189;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get financeCopy190;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get financeCopy191;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose a category to confirm'**
  String get financeCopy192;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Impulse purchase? Take a moment before confirming'**
  String get financeCopy193;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get financeCopy194;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Saved on your device — will send when online'**
  String get financeCopy195;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that category. Try again.'**
  String get financeCopy196;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'All caught up'**
  String get financeCopy197;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get financeCopy198;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Back to Finance'**
  String get financeCopy199;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'1–5 choose category · Enter confirm · S skip · U undo'**
  String get financeCopy200;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Unknown merchant'**
  String get financeCopy201;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Set up iOS Shortcuts'**
  String get financeCopy202;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Connect your Egyptian bank, InstaPay and Vodafone Cash alerts in a few taps.'**
  String get financeCopy203;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Apple Pay Tap-to-Pay'**
  String get financeCopy204;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Banque Misr'**
  String get financeCopy205;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'CIB'**
  String get financeCopy206;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'NBE'**
  String get financeCopy207;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'QNB Alahli'**
  String get financeCopy208;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'InstaPay'**
  String get financeCopy209;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Vodafone Cash'**
  String get financeCopy210;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Personal Automation for NFC payments'**
  String get financeCopy211;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bank SMS alerts'**
  String get financeCopy212;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Card and account SMS alerts'**
  String get financeCopy213;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Transfer notifications'**
  String get financeCopy214;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Wallet SMS notifications'**
  String get financeCopy215;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Back to sources'**
  String get financeCopy216;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Back to automation'**
  String get financeCopy217;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get financeCopy218;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get financeCopy219;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}: {label}'**
  String financeCopy220(String step, String total, String label);

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose a source'**
  String get financeCopy221;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Loading template details…'**
  String get financeCopy222;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh template details'**
  String get financeCopy223;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Showing the bundled setup details. Check your connection and try again.'**
  String get financeCopy224;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Personal Automation steps'**
  String get financeCopy225;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Open the Shortcuts app → Automation tab → New Automation → NFC.'**
  String get financeCopy226;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose Run Immediately and turn off Ask Before Running.'**
  String get financeCopy227;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add the “Capture Wallet Transaction” action (records the wallet transaction).'**
  String get financeCopy228;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Return here and tap Analyze message to preview the result.'**
  String get financeCopy229;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Open the Shortcuts app → Automation tab → New Automation → “Message received”.'**
  String get financeCopy230;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Set the sender filter to this source’s sender ID (shown in the source card above).'**
  String get financeCopy231;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add the “Capture Bank SMS” action (records the bank message), then wire its Message Text field to the incoming message content.'**
  String get financeCopy232;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Sender IDs'**
  String get financeCopy233;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Use these in the message automation’s sender filter.'**
  String get financeCopy234;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Message keywords'**
  String get financeCopy235;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Apple Pay needs no template. Create the NFC automation, then add the Capture Wallet Transaction action.'**
  String get financeCopy236;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Shortcut template'**
  String get financeCopy237;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'The template is a JSON configuration with this source’s sender IDs and trigger keywords. Share it to Files so it stays with your notes while you build the automation.'**
  String get financeCopy238;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Share template'**
  String get financeCopy239;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Opening share sheet…'**
  String get financeCopy240;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Opened share options for ⁨{name}⁩'**
  String financeCopy241(String name);

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the share sheet on this device. Try again after updating the app.'**
  String get financeCopy242;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Try sharing again'**
  String get financeCopy243;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Continue to preview'**
  String get financeCopy244;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get financeCopy245;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'An iPhone with the Shortcuts app'**
  String get financeCopy246;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bank or wallet SMS alerts enabled'**
  String get financeCopy247;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'A few minutes to create one automation per source'**
  String get financeCopy248;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Automatic capture is available on iPhone'**
  String get financeCopy249;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bank and wallet SMS capture uses iOS Shortcuts, which only runs on iPhone. On this device, you can add expenses manually from Finance.'**
  String get financeCopy250;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'What works on this device'**
  String get financeCopy251;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Log expenses and transfers manually from Finance. They sync to all your devices.'**
  String get financeCopy252;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Automatic capture'**
  String get financeCopy253;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Set up automatic capture with iOS Shortcuts'**
  String get financeCopy254;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Available on iPhone — tap to learn what works here'**
  String get financeCopy255;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Preview SMS parser'**
  String get financeCopy256;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Paste an Arabic or English bank, InstaPay or Vodafone Cash SMS.'**
  String get financeCopy257;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Preview only — nothing is added to your transactions.'**
  String get financeCopy258;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Bank or wallet SMS'**
  String get financeCopy259;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'e.g. Debited EGP 450.00 from your card at Zayed Coffee'**
  String get financeCopy260;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Analyze message'**
  String get financeCopy261;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Analyzing message…'**
  String get financeCopy262;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Add a message first'**
  String get financeCopy263;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Paste a bank or wallet SMS, then tap Analyze message.'**
  String get financeCopy264;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Counterparty'**
  String get financeCopy265;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Institution'**
  String get financeCopy266;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Wallet guess'**
  String get financeCopy267;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Not matched to a wallet'**
  String get financeCopy268;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Predicted category'**
  String get financeCopy269;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Needs a category'**
  String get financeCopy270;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t parse this message'**
  String get financeCopy271;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Make sure the message includes an amount, a currency and a word like “debit” or “transfer”, then try again.'**
  String get financeCopy272;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t analyze this message right now'**
  String get financeCopy273;

  /// Migrated feature copy (FinanceStrings).
  ///
  /// In en, this message translates to:
  /// **'No internet connection — try again when you\'re back online.'**
  String get financeCopy274;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Future Self'**
  String get futureSelfCopy1;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Ask Coach'**
  String get futureSelfCopy2;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'North Star'**
  String get futureSelfCopy3;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Vision'**
  String get futureSelfCopy4;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Anti-Vision'**
  String get futureSelfCopy5;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'No vision written yet — one sentence is enough.'**
  String get futureSelfCopy6;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'You haven\'t named what you refuse to become yet.'**
  String get futureSelfCopy7;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get futureSelfCopy8;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'No identity statements yet.'**
  String get futureSelfCopy9;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Active season'**
  String get futureSelfCopy10;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get futureSelfCopy11;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Goal Tree'**
  String get futureSelfCopy12;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'No goals yet — add the Boss Fight you are working on this season.'**
  String get futureSelfCopy13;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Add your first goal'**
  String get futureSelfCopy14;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Coach'**
  String get futureSelfCopy15;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Ask your coach about your week, or start with a suggestion.'**
  String get futureSelfCopy16;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Message your coach'**
  String get futureSelfCopy17;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get futureSelfCopy18;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get futureSelfCopy19;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get futureSelfCopy20;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Load earlier messages'**
  String get futureSelfCopy21;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get futureSelfCopy22;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Conversation history'**
  String get futureSelfCopy23;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get futureSelfCopy24;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Untitled conversation'**
  String get futureSelfCopy25;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'No saved conversations yet.'**
  String get futureSelfCopy26;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete conversation'**
  String get futureSelfCopy27;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get futureSelfCopy28;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Coach is replying…'**
  String get futureSelfCopy29;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Coach is thinking…'**
  String get futureSelfCopy30;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Reply stopped. You can regenerate it.'**
  String get futureSelfCopy31;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Context · Active season: {season}'**
  String futureSelfCopy32(String season);

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Conversation saved'**
  String get futureSelfCopy33;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Loading your Future Self…'**
  String get futureSelfCopy34;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Your Future Self starts with one sentence.'**
  String get futureSelfCopy35;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Write your vision and what you refuse to become — your goals gather here.'**
  String get futureSelfCopy36;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Write your North Star'**
  String get futureSelfCopy37;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get futureSelfCopy38;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Showing saved data — reconnecting…'**
  String get futureSelfCopy39;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your Future Self'**
  String get futureSelfCopy40;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your data. Check your connection and try again.'**
  String get futureSelfCopy41;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get futureSelfCopy42;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'The service is briefly unavailable. Try again in a moment.'**
  String get futureSelfCopy43;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send'**
  String get futureSelfCopy44;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Reconnect and send again.'**
  String get futureSelfCopy45;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'The coach service is taking a breather. Try again shortly.'**
  String get futureSelfCopy46;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'That message couldn\'t be sent. Check it and try again.'**
  String get futureSelfCopy47;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'This conversation is no longer available. Start a new one.'**
  String get futureSelfCopy48;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send your message. Try again.'**
  String get futureSelfCopy49;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached today\'s coach limit.'**
  String get futureSelfCopy50;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Try again at {time}.'**
  String futureSelfCopy51(String time);

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get futureSelfCopy52;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Acquisition ROI'**
  String get futureSelfCopy53;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Explore in Knowledge'**
  String get futureSelfCopy54;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get futureSelfCopy55;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Best value'**
  String get futureSelfCopy56;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Budget check'**
  String get futureSelfCopy57;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Weekly Life Review'**
  String get futureSelfCopy58;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Week of {dateLabel}'**
  String futureSelfCopy59(String dateLabel);

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Ask about this review'**
  String get futureSelfCopy60;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Supervisor Proposal'**
  String get futureSelfCopy61;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Changes only apply after your approval.'**
  String get futureSelfCopy62;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get futureSelfCopy63;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get futureSelfCopy64;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Shifted'**
  String get futureSelfCopy65;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get futureSelfCopy66;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Awaiting your approval'**
  String get futureSelfCopy67;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'MCP tool approval'**
  String get futureSelfCopy68;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get futureSelfCopy69;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get futureSelfCopy70;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Tool'**
  String get futureSelfCopy71;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Arguments'**
  String get futureSelfCopy72;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Approval-gated write — nothing runs until you approve.'**
  String get futureSelfCopy73;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Read-only tool — no changes are made.'**
  String get futureSelfCopy74;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Approved.'**
  String get futureSelfCopy75;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Denied. Nothing ran.'**
  String get futureSelfCopy76;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'This approval expired. Ask your coach again.'**
  String get futureSelfCopy77;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get futureSelfCopy78;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get futureSelfCopy79;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'That action didn’t go through. Try again.'**
  String get futureSelfCopy80;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Run weekly review'**
  String get futureSelfCopy81;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Preparing your weekly review…'**
  String get futureSelfCopy82;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Your weekly review is ready.'**
  String get futureSelfCopy83;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Your weekly review is queued.'**
  String get futureSelfCopy84;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Coach quota is full right now ({percent}% used).'**
  String futureSelfCopy85(String percent);

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Weekly review couldn\'t run right now. Try again.'**
  String get futureSelfCopy86;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Coach quota · {remaining} of {limit} left today'**
  String futureSelfCopy87(String remaining, String limit);

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Coach quota · {percent}% used today'**
  String futureSelfCopy88(String percent);

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Resets at {time}'**
  String futureSelfCopy89(String time);

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit North Star'**
  String get futureSelfCopy90;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit Goal Tree'**
  String get futureSelfCopy91;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'What do you refuse to become?'**
  String get futureSelfCopy92;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Vision · {pillarLabel}'**
  String futureSelfCopy93(String pillarLabel);

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'One per line — \"I am …\"'**
  String get futureSelfCopy94;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'e.g. Business Launch Season'**
  String get futureSelfCopy95;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get futureSelfCopy96;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get futureSelfCopy97;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get futureSelfCopy98;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Add at least one vision, anti-vision or identity line.'**
  String get futureSelfCopy99;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Add between 1 and 3 Boss Fights.'**
  String get futureSelfCopy100;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Give every goal a title.'**
  String get futureSelfCopy101;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Boss Fight'**
  String get futureSelfCopy102;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Daily Lever'**
  String get futureSelfCopy103;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Add Boss Fight'**
  String get futureSelfCopy104;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Add Daily Lever'**
  String get futureSelfCopy105;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get futureSelfCopy106;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Goal title'**
  String get futureSelfCopy107;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Supports'**
  String get futureSelfCopy108;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Reconnect and save again.'**
  String get futureSelfCopy109;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Saving is briefly unavailable. Try again in a moment.'**
  String get futureSelfCopy110;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Some fields weren\'t accepted. Check them and try again.'**
  String get futureSelfCopy111;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Your changes didn\'t save. Try again.'**
  String get futureSelfCopy112;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Unsupported card'**
  String get futureSelfCopy113;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Deen'**
  String get futureSelfCopy114;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get futureSelfCopy115;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Career'**
  String get futureSelfCopy116;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get futureSelfCopy117;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get futureSelfCopy118;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get futureSelfCopy119;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get futureSelfCopy120;

  /// Migrated feature copy (FutureSelfStrings).
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get futureSelfCopy121;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Knowledge Library'**
  String get knowledgeCopy1;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get knowledgeCopy2;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get knowledgeCopy3;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Before you buy'**
  String get knowledgeCopy4;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get knowledgeCopy5;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Search & compare'**
  String get knowledgeCopy6;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Loading your library…'**
  String get knowledgeCopy7;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline — showing your cached library. It refreshes when you reconnect.'**
  String get knowledgeCopy8;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your library.'**
  String get knowledgeCopy9;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get knowledgeCopy10;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get knowledgeCopy11;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get knowledgeCopy12;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get knowledgeCopy13;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get knowledgeCopy14;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add a book or course'**
  String get knowledgeCopy15;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Start your library'**
  String get knowledgeCopy16;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add the books, courses, and skills you already own — we\'ll rank them against your current season.'**
  String get knowledgeCopy17;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get knowledgeCopy18;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get knowledgeCopy19;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get knowledgeCopy20;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Article'**
  String get knowledgeCopy21;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Skill'**
  String get knowledgeCopy22;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Progress {pct}%'**
  String knowledgeCopy23(String pct);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Goal relevance {pct}%'**
  String knowledgeCopy24(String pct);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Not scored yet'**
  String get knowledgeCopy25;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Convert to action'**
  String get knowledgeCopy26;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Saved as a 7-day experiment'**
  String get knowledgeCopy27;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Saved as a micro-habit'**
  String get knowledgeCopy28;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Saved as a ClickUp task'**
  String get knowledgeCopy29;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Converted'**
  String get knowledgeCopy30;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Search your library'**
  String get knowledgeCopy31;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get knowledgeCopy32;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get knowledgeCopy33;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Filter by type'**
  String get knowledgeCopy34;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get knowledgeCopy35;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Goal relevance'**
  String get knowledgeCopy36;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get knowledgeCopy37;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Recently updated'**
  String get knowledgeCopy38;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Title (A–Z)'**
  String get knowledgeCopy39;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'No matches in your library'**
  String get knowledgeCopy40;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Try a different search or clear the filters.'**
  String get knowledgeCopy41;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get knowledgeCopy42;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Open details'**
  String get knowledgeCopy43;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get knowledgeCopy44;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get knowledgeCopy45;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get knowledgeCopy46;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get knowledgeCopy47;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Decrease progress'**
  String get knowledgeCopy48;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Increase progress'**
  String get knowledgeCopy49;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t update your progress. Try again.'**
  String get knowledgeCopy50;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String knowledgeCopy51(String title);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'It will be removed from your library. You can undo right after.'**
  String get knowledgeCopy52;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Removed from your library.'**
  String get knowledgeCopy53;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t delete that. Try again.'**
  String get knowledgeCopy54;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t restore that. Try again.'**
  String get knowledgeCopy55;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get knowledgeCopy56;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get knowledgeCopy57;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get knowledgeCopy58;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save that. Try again.'**
  String get knowledgeCopy59;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get knowledgeCopy60;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Add the first insight you want to remember.'**
  String get knowledgeCopy61;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add a note…'**
  String get knowledgeCopy62;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get knowledgeCopy63;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Note added.'**
  String get knowledgeCopy64;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t add that note. Try again.'**
  String get knowledgeCopy65;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the notes.'**
  String get knowledgeCopy66;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Experiments'**
  String get knowledgeCopy67;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose how to turn “{itemTitle}” into a concrete step.'**
  String knowledgeCopy68(String itemTitle);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'7-day experiment'**
  String get knowledgeCopy69;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Micro-habit'**
  String get knowledgeCopy70;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'ClickUp task'**
  String get knowledgeCopy71;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Tracked as a 7-day experiment.'**
  String get knowledgeCopy72;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'A small daily habit in Health & Habits.'**
  String get knowledgeCopy73;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'A task in your private ClickUp list.'**
  String get knowledgeCopy74;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Action title'**
  String get knowledgeCopy75;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'What will you do?'**
  String get knowledgeCopy76;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add a short action title.'**
  String get knowledgeCopy77;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Extra details (optional)'**
  String get knowledgeCopy78;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get knowledgeCopy79;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t convert that. Check your connection and try again.'**
  String get knowledgeCopy80;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add to your library'**
  String get knowledgeCopy81;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'ISBN'**
  String get knowledgeCopy82;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get knowledgeCopy83;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get knowledgeCopy84;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'ISBN (type or scan)'**
  String get knowledgeCopy85;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get knowledgeCopy86;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that barcode. Try again.'**
  String get knowledgeCopy87;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Link (https://…)'**
  String get knowledgeCopy88;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get knowledgeCopy89;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get knowledgeCopy90;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Author (optional)'**
  String get knowledgeCopy91;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get knowledgeCopy92;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get knowledgeCopy93;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Topics (optional)'**
  String get knowledgeCopy94;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get knowledgeCopy95;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Topics, comma separated (optional)'**
  String get knowledgeCopy96;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add to library'**
  String get knowledgeCopy97;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t add that. Check your connection and try again.'**
  String get knowledgeCopy98;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add a title so you can find it later.'**
  String get knowledgeCopy99;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'No included courses yet — we\'re still looking.'**
  String get knowledgeCopy100;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Indexing included courses…'**
  String get knowledgeCopy101;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the included courses.'**
  String get knowledgeCopy102;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'No included courses found for this subscription.'**
  String get knowledgeCopy103;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Included courses'**
  String get knowledgeCopy104;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Included courses ({countText})'**
  String knowledgeCopy105(String countText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'{minutesText} min used in 30 days'**
  String knowledgeCopy106(String minutesText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'30-day usage {pct}%'**
  String knowledgeCopy107(String pct);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Renews {valueText}'**
  String knowledgeCopy108(String valueText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Renewal date unknown'**
  String get knowledgeCopy109;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'weekly'**
  String get knowledgeCopy110;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'monthly'**
  String get knowledgeCopy111;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'quarterly'**
  String get knowledgeCopy112;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'yearly'**
  String get knowledgeCopy113;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'weekly'**
  String get knowledgeCopy114;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'monthly'**
  String get knowledgeCopy115;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'yearly'**
  String get knowledgeCopy116;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Your subscriptions will appear here'**
  String get knowledgeCopy117;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We detect them from your Finance transactions automatically, or you can register one manually now.'**
  String get knowledgeCopy118;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Register a subscription'**
  String get knowledgeCopy119;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit subscription'**
  String get knowledgeCopy120;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get knowledgeCopy121;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Platform name (e.g. Coursera)'**
  String get knowledgeCopy122;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get knowledgeCopy123;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get knowledgeCopy124;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Billing cycle'**
  String get knowledgeCopy125;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Cost per cycle (e.g. 299.00)'**
  String get knowledgeCopy126;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Currency (EGP)'**
  String get knowledgeCopy127;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Next renewal date (optional)'**
  String get knowledgeCopy128;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get knowledgeCopy129;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get knowledgeCopy130;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get knowledgeCopy131;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add a platform name.'**
  String get knowledgeCopy132;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid cost (e.g. 299.00).'**
  String get knowledgeCopy133;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t register that. Check your connection and try again.'**
  String get knowledgeCopy134;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Mark as cancelled'**
  String get knowledgeCopy135;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Mark {platform} as cancelled?'**
  String knowledgeCopy136(String platform);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'This only updates your library after you cancel with the provider.'**
  String get knowledgeCopy137;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Mark as cancelled'**
  String get knowledgeCopy138;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save that subscription. Try again.'**
  String get knowledgeCopy139;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Subscription updated.'**
  String get knowledgeCopy140;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get knowledgeCopy141;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Sync from Finance'**
  String get knowledgeCopy142;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get knowledgeCopy143;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Finance checked — {detected} detected, {created} new.'**
  String knowledgeCopy144(String detected, String created);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t sync with Finance. Try again.'**
  String get knowledgeCopy145;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Last synced {date}'**
  String knowledgeCopy146(String date);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Course added to your Owned shelf.'**
  String get knowledgeCopy147;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the course. Try again.'**
  String get knowledgeCopy148;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'{minutesText} min'**
  String knowledgeCopy149(String minutesText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Used {minutesText} min in the last 30 days.'**
  String knowledgeCopy150(String minutesText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Queue included course'**
  String get knowledgeCopy151;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancelling saves you {valueText} a year.'**
  String knowledgeCopy152(String valueText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'How to cancel'**
  String get knowledgeCopy153;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t queue the course. Try again.'**
  String get knowledgeCopy154;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Included course added to your Owned shelf.'**
  String get knowledgeCopy155;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'How to cancel {platform}'**
  String knowledgeCopy156(String platform);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'To cancel, open the {platform} app or website. Cancelling saves you {valueText} a year.'**
  String knowledgeCopy157(String platform, String valueText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'What do you need to learn or buy? We check what you own and already pay for first.'**
  String get knowledgeCopy158;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We check your library first, then your subscriptions, then free web options — and only then paid options.'**
  String get knowledgeCopy159;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'e.g. persuasion, pricing, chess'**
  String get knowledgeCopy160;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get knowledgeCopy161;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Searching your library, subscriptions, and the web…'**
  String get knowledgeCopy162;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Try'**
  String get knowledgeCopy163;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t finish that search.'**
  String get knowledgeCopy164;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Search is unavailable right now.'**
  String get knowledgeCopy165;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline.'**
  String get knowledgeCopy166;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached today\'s search limit.'**
  String get knowledgeCopy167;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'That search is too long.'**
  String get knowledgeCopy168;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'The web search service is temporarily down. Your library and subscriptions still work — try again later.'**
  String get knowledgeCopy169;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Reconnect, then try the search again.'**
  String get knowledgeCopy170;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Try again tomorrow, or check your library directly.'**
  String get knowledgeCopy171;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Shorten it to 200 characters or fewer.'**
  String get knowledgeCopy172;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Nothing matched “{query}” yet.'**
  String knowledgeCopy173(String query);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Try a broader topic like \'pricing\'.'**
  String get knowledgeCopy174;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Web results are limited right now — showing what we could check.'**
  String get knowledgeCopy175;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Value-first result'**
  String get knowledgeCopy176;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'what you already own'**
  String get knowledgeCopy177;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'included in your subscriptions'**
  String get knowledgeCopy178;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'best free alternative'**
  String get knowledgeCopy179;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'best-value paid option'**
  String get knowledgeCopy180;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get knowledgeCopy181;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Start here — {valueText}'**
  String knowledgeCopy182(String valueText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get knowledgeCopy183;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Included in your subscriptions'**
  String get knowledgeCopy184;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Best free alternative'**
  String get knowledgeCopy185;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Best paid option'**
  String get knowledgeCopy186;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Included in {provider} (you already pay {valueText})'**
  String knowledgeCopy187(String provider, String valueText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Price: {price}'**
  String knowledgeCopy188(String price);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Self-Growth budget remaining: {valueText}'**
  String knowledgeCopy189(String valueText);

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Within this month\'s budget'**
  String get knowledgeCopy190;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'This would exceed this month\'s budget'**
  String get knowledgeCopy191;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'No purchase needed — your library and subscriptions already cover this.'**
  String get knowledgeCopy192;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get knowledgeCopy193;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Link copied.'**
  String get knowledgeCopy194;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Add to library'**
  String get knowledgeCopy195;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add that to your library. Try again.'**
  String get knowledgeCopy196;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'Added to your library.'**
  String get knowledgeCopy197;

  /// Migrated feature copy (KnowledgeStrings).
  ///
  /// In en, this message translates to:
  /// **'No link available'**
  String get knowledgeCopy198;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memoryInspectorCopy1;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Review, pin, edit or forget what Laya remembers'**
  String get memoryInspectorCopy2;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Loading your memory…'**
  String get memoryInspectorCopy3;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Refreshing…'**
  String get memoryInspectorCopy4;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Search your memory'**
  String get memoryInspectorCopy5;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get memoryInspectorCopy6;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get memoryInspectorCopy7;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Historical'**
  String get memoryInspectorCopy8;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get memoryInspectorCopy9;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Deen'**
  String get memoryInspectorCopy10;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get memoryInspectorCopy11;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Career'**
  String get memoryInspectorCopy12;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get memoryInspectorCopy13;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get memoryInspectorCopy14;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get memoryInspectorCopy15;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Growth'**
  String get memoryInspectorCopy16;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'No memories yet.'**
  String get memoryInspectorCopy17;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Laya remembers facts as you use LifeOS — they\'ll appear here.'**
  String get memoryInspectorCopy18;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get memoryInspectorCopy19;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'No results for \"{valueText}\".'**
  String memoryInspectorCopy20(String valueText);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Try a different pillar or a shorter word.'**
  String get memoryInspectorCopy21;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline — showing your cached memory. It syncs when you reconnect.'**
  String get memoryInspectorCopy22;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your memory.'**
  String get memoryInspectorCopy23;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get memoryInspectorCopy24;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get memoryInspectorCopy25;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t finish that action.'**
  String get memoryInspectorCopy26;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get memoryInspectorCopy27;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get memoryInspectorCopy28;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get memoryInspectorCopy29;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get memoryInspectorCopy30;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get memoryInspectorCopy31;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get memoryInspectorCopy32;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Room Mic'**
  String get memoryInspectorCopy33;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get memoryInspectorCopy34;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Smart Glasses'**
  String get memoryInspectorCopy35;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'MCP Tool'**
  String get memoryInspectorCopy36;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Usage Data'**
  String get memoryInspectorCopy37;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Importance {percent}%'**
  String memoryInspectorCopy38(String percent);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Since {start}'**
  String memoryInspectorCopy39(String start);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Valid {start} → {valueText}'**
  String memoryInspectorCopy40(String start, String valueText);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Superseded'**
  String get memoryInspectorCopy41;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Replaced by: {successor}'**
  String memoryInspectorCopy42(String successor);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Replaced by a newer fact'**
  String get memoryInspectorCopy43;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Core memory {used} / {limit} tokens'**
  String memoryInspectorCopy44(String used, String limit);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Core memory {used} tokens'**
  String memoryInspectorCopy45(String used);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Core memory is full'**
  String get memoryInspectorCopy46;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Edit memory'**
  String get memoryInspectorCopy47;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Fact'**
  String get memoryInspectorCopy48;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Pillar'**
  String get memoryInspectorCopy49;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'No pillar'**
  String get memoryInspectorCopy50;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Importance (0–100%)'**
  String get memoryInspectorCopy51;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get memoryInspectorCopy52;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get memoryInspectorCopy53;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get memoryInspectorCopy54;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter an importance between 0 and 100%.'**
  String get memoryInspectorCopy55;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Write the fact first.'**
  String get memoryInspectorCopy56;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Forget this memory?'**
  String get memoryInspectorCopy57;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We\'ll delete this fact permanently. This can\'t be undone.'**
  String get memoryInspectorCopy58;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Forget memory'**
  String get memoryInspectorCopy59;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Your pinned core memory is full (800 tokens). Unpin a fact first.'**
  String get memoryInspectorCopy60;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t update the pin. Try again.'**
  String get memoryInspectorCopy61;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t delete the memory. Try again.'**
  String get memoryInspectorCopy62;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save the edit. Try again.'**
  String get memoryInspectorCopy63;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Memory forgotten'**
  String get memoryInspectorCopy64;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get memoryInspectorCopy65;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Memory restored'**
  String get memoryInspectorCopy66;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t restore the memory.'**
  String get memoryInspectorCopy67;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Pin updated'**
  String get memoryInspectorCopy68;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get memoryInspectorCopy69;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Fact details'**
  String get memoryInspectorCopy70;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Select a fact to see its source, history and actions.'**
  String get memoryInspectorCopy71;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get memoryInspectorCopy72;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Excerpt'**
  String get memoryInspectorCopy73;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get memoryInspectorCopy74;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Captured on'**
  String get memoryInspectorCopy75;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'With'**
  String get memoryInspectorCopy76;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get memoryInspectorCopy77;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'No earlier version of this fact.'**
  String get memoryInspectorCopy78;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'History isn\'t available right now.'**
  String get memoryInspectorCopy79;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Supersedes'**
  String get memoryInspectorCopy80;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Superseded by'**
  String get memoryInspectorCopy81;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get memoryInspectorCopy82;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Historical'**
  String get memoryInspectorCopy83;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get memoryInspectorCopy84;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'A newer fact'**
  String get memoryInspectorCopy85;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total}'**
  String memoryInspectorCopy86(String shown, String total);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get memoryInspectorCopy87;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Loading more…'**
  String get memoryInspectorCopy88;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load more facts. Try again.'**
  String get memoryInspectorCopy89;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get memoryInspectorCopy90;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get memoryInspectorCopy91;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'{countText} selected'**
  String memoryInspectorCopy92(String countText);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Pin selected'**
  String get memoryInspectorCopy93;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Unpin selected'**
  String get memoryInspectorCopy94;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get memoryInspectorCopy95;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Forget selected memories?'**
  String get memoryInspectorCopy96;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We\'ll delete {countText} facts permanently. This can\'t be undone.'**
  String memoryInspectorCopy97(String countText);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'{countText} facts updated'**
  String memoryInspectorCopy98(String countText);

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t finish the bulk action.'**
  String get memoryInspectorCopy99;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get memoryInspectorCopy100;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'Check the highlighted fields and try again.'**
  String get memoryInspectorCopy101;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'This fact no longer exists.'**
  String get memoryInspectorCopy102;

  /// Migrated feature copy (MemoryInspectorStrings).
  ///
  /// In en, this message translates to:
  /// **'The fact text is too long.'**
  String get memoryInspectorCopy103;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Horizon'**
  String get horizonCopy1;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get horizonCopy2;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get horizonCopy3;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get horizonCopy4;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get horizonCopy5;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get horizonCopy6;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get horizonCopy7;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get horizonCopy8;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Manage calendars'**
  String get horizonCopy9;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Calendars & connections'**
  String get horizonCopy10;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Start from today’s Horizon'**
  String get horizonCopy11;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Connect Google Calendar to see your busy blocks, prayer anchors, and today’s Highlight on one timeline.'**
  String get horizonCopy12;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Connect Google Calendar or allow Apple Calendar to see your busy blocks, prayer anchors, and today’s Highlight on one timeline.'**
  String get horizonCopy13;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Connect a calendar'**
  String get horizonCopy14;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Your day is clear'**
  String get horizonCopy15;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'No blocks are scheduled today. Your prayer anchors and Highlight still shape the day.'**
  String get horizonCopy16;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Horizon couldn’t load'**
  String get horizonCopy17;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load your Horizon just now. Check your connection and try again.'**
  String get horizonCopy18;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Offline — showing your last saved data'**
  String get horizonCopy19;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String horizonCopy20(String time);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Loading your Horizon'**
  String get horizonCopy21;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Today’s Highlight'**
  String get horizonCopy22;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'No Highlight locked yet.'**
  String get horizonCopy23;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Prayer anchors'**
  String get horizonCopy24;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get horizonCopy25;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get horizonCopy26;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Jumu’ah'**
  String get horizonCopy27;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get horizonCopy28;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get horizonCopy29;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get horizonCopy30;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get horizonCopy31;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose your city to see prayer anchors.'**
  String get horizonCopy32;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose city'**
  String get horizonCopy33;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Change city'**
  String get horizonCopy34;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load prayer times right now. Try again.'**
  String get horizonCopy35;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Next · {name} {time}'**
  String horizonCopy36(String name, String time);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'{span} awake left'**
  String horizonCopy37(String span);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Today’s timeline'**
  String get horizonCopy38;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Nothing is scheduled today. Add a block or enjoy the open space.'**
  String get horizonCopy39;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Nothing is scheduled yet. Connect a calendar to bring in your blocks.'**
  String get horizonCopy40;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get horizonCopy41;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get horizonCopy42;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'LifeOS block'**
  String get horizonCopy43;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'External event'**
  String get horizonCopy44;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get horizonCopy45;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Proposed block'**
  String get horizonCopy46;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Event details'**
  String get horizonCopy47;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get horizonCopy48;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get horizonCopy49;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get horizonCopy50;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get horizonCopy51;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get horizonCopy52;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get horizonCopy53;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get horizonCopy54;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'ClickUp tasks appear here after a workspace is connected.'**
  String get horizonCopy55;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Hide done'**
  String get horizonCopy56;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Show done'**
  String get horizonCopy57;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Mark done: {title}'**
  String horizonCopy58(String title);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Task marked done.'**
  String get horizonCopy59;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t complete the task. Try again.'**
  String get horizonCopy60;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Log 25 min focus'**
  String get horizonCopy61;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Focus time logged.'**
  String get horizonCopy62;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t log focus time. Try again.'**
  String get horizonCopy63;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get horizonCopy64;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Due {valueText}'**
  String horizonCopy65(String valueText);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Screen time ledger'**
  String get horizonCopy66;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Deep work'**
  String get horizonCopy67;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Maintenance work'**
  String get horizonCopy68;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Drift'**
  String get horizonCopy69;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'No tracked sessions yet today. Sessions you run in Today appear here.'**
  String get horizonCopy70;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Focus session running'**
  String get horizonCopy71;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Focus score'**
  String get horizonCopy72;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Auto-Block Rules'**
  String get horizonCopy73;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose which protected windows LifeOS may hold on your calendar for you. Everything else keeps asking for your approval first.'**
  String get horizonCopy74;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Auto-blocked events carry the {valueText} tag so you can tell them apart at a glance.'**
  String horizonCopy75(String valueText);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Hold your locked Highlight window so meetings don’t land on it.'**
  String get horizonCopy76;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Prayer time buffers'**
  String get horizonCopy77;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Keep a quiet buffer around each prayer anchor.'**
  String get horizonCopy78;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Wind-down protection'**
  String get horizonCopy79;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Keep the time before sleep free of new blocks.'**
  String get horizonCopy80;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'{valueText} min buffer'**
  String horizonCopy81(String valueText);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Reduce buffer by 5 minutes'**
  String get horizonCopy82;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Add 5 minutes to buffer'**
  String get horizonCopy83;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load Auto-Block Rules. Try again.'**
  String get horizonCopy84;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save this rule. Try again.'**
  String get horizonCopy85;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Auto-Block Rules aren’t available on this server yet. Your calendar stays on propose-and-ask.'**
  String get horizonCopy86;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Google Calendar'**
  String get horizonCopy87;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Connect Google Calendar to see your events and busy blocks here.'**
  String get horizonCopy88;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Connect Google Calendar'**
  String get horizonCopy89;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Opening Google…'**
  String get horizonCopy90;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Finish signing in in your browser, then return here.'**
  String get horizonCopy91;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get horizonCopy92;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Check connection'**
  String get horizonCopy93;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Connected as {valueText}'**
  String horizonCopy94(String valueText);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Last sync {time}'**
  String horizonCopy95(String time);

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get horizonCopy96;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Your Google connection expired. Reconnect to keep syncing.'**
  String get horizonCopy97;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Disconnect Google Calendar'**
  String get horizonCopy98;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Disconnect Google Calendar?'**
  String get horizonCopy99;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'LifeOS stops syncing your Google events. Blocks LifeOS already wrote to Google Calendar stay there.'**
  String get horizonCopy100;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Keep connected'**
  String get horizonCopy101;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get horizonCopy102;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Google Calendar disconnected.'**
  String get horizonCopy103;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Google Calendar connected.'**
  String get horizonCopy104;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t disconnect Google Calendar. Try again.'**
  String get horizonCopy105;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Apple Calendar'**
  String get horizonCopy106;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'See your Apple Calendar busy blocks next to your day.'**
  String get horizonCopy107;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Allow Apple Calendar access'**
  String get horizonCopy108;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Apple Calendar is connected.'**
  String get horizonCopy109;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn’t access Apple Calendar. Turn on access in Settings to sync your events.'**
  String get horizonCopy110;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get horizonCopy111;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Apple Calendar sync is available on iPhone only for now.'**
  String get horizonCopy112;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'You did not grant access. Connect again whenever you are ready.'**
  String get horizonCopy113;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'This connection request is no longer valid. Start again.'**
  String get horizonCopy114;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'The connection request expired. Start again.'**
  String get horizonCopy115;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Google Calendar isn’t configured on this server yet. Contact support or try again later.'**
  String get horizonCopy116;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Google didn’t complete the sign-in. Try again.'**
  String get horizonCopy117;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Check your connection, then try again.'**
  String get horizonCopy118;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the browser. Try again.'**
  String get horizonCopy119;

  /// Migrated feature copy (HorizonStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn’t connect Google Calendar. Try again.'**
  String get horizonCopy120;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsCopy1;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsCopy2;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Focus & Grace'**
  String get settingsCopy3;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Appearance & Language'**
  String get settingsCopy4;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Connectors'**
  String get settingsCopy5;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Privacy & Security'**
  String get settingsCopy6;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Data & Memory'**
  String get settingsCopy7;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsCopy8;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get settingsCopy9;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get settingsCopy10;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Signed in as {valueText}'**
  String settingsCopy11(String valueText);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsCopy12;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Sign out of LifeOS?'**
  String get settingsCopy13;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'ll need to sign in again on this device. Your synced data stays safe in your account.'**
  String get settingsCopy14;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsCopy15;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCopy16;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign out. Try again.'**
  String get settingsCopy17;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Your identity, active devices and signed-in session.'**
  String get settingsCopy18;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Grace Mode'**
  String get settingsCopy19;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Soften focus limits and blocking for one day without losing your momentum.'**
  String get settingsCopy20;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'On for today'**
  String get settingsCopy21;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsCopy22;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Grace Mode is on for today.'**
  String get settingsCopy23;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Grace Mode is off.'**
  String get settingsCopy24;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update Grace Mode. Try again.'**
  String get settingsCopy25;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get settingsCopy26;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Prayer Auto-Pause'**
  String get settingsCopy27;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Pause Laser Mode automatically when prayer time begins.'**
  String get settingsCopy28;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsCopy29;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update Prayer Auto-Pause. Try again.'**
  String get settingsCopy30;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Prayer times location'**
  String get settingsCopy31;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'LifeOS stores this location with your account only to compute prayer times and pause Laser Mode on time. You can change it anytime.'**
  String get settingsCopy32;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'No location chosen yet'**
  String get settingsCopy33;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Choose city'**
  String get settingsCopy34;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Change city'**
  String get settingsCopy35;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Prayer location'**
  String get settingsCopy36;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your prayer location. Try again.'**
  String get settingsCopy37;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Prayer location saved.'**
  String get settingsCopy38;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Theme and language apply across the app and the Menu Bar popover.'**
  String get settingsCopy39;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Google Calendar'**
  String get settingsCopy40;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get settingsCopy41;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get settingsCopy42;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get settingsCopy43;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get settingsCopy44;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get settingsCopy45;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load connector status. Try again.'**
  String get settingsCopy46;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start connecting. Try again.'**
  String get settingsCopy47;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Connect {name}'**
  String settingsCopy48(String name);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Open this secure link in your browser to finish connecting your account.'**
  String get settingsCopy49;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get settingsCopy50;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Link copied.'**
  String get settingsCopy51;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'This connector isn\'t available on your server yet.'**
  String get settingsCopy52;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Disconnect {name}?'**
  String settingsCopy53(String name);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'LifeOS will stop syncing with {name} until you reconnect it.'**
  String settingsCopy54(String name);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'{name} disconnected.'**
  String settingsCopy55(String name);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Biometric App Lock'**
  String get settingsCopy56;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Face ID / Touch ID App Lock'**
  String get settingsCopy57;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Fingerprint App Lock'**
  String get settingsCopy58;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Touch ID App Lock'**
  String get settingsCopy59;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Ask for your biometrics before opening LifeOS on this device.'**
  String get settingsCopy60;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Ask for Face ID or Touch ID before opening LifeOS on this device.'**
  String get settingsCopy61;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Ask for your fingerprint before opening LifeOS on this device.'**
  String get settingsCopy62;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Ask for Touch ID before opening LifeOS on this device.'**
  String get settingsCopy63;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Verify to lock LifeOS on this device.'**
  String get settingsCopy64;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update App Lock. Try again.'**
  String get settingsCopy65;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get settingsCopy66;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Sign in on your phone or Mac. Sign out any device you no longer use.'**
  String get settingsCopy67;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get settingsCopy68;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Last seen {valueText}'**
  String settingsCopy69(String valueText);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get settingsCopy70;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Rename device'**
  String get settingsCopy71;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get settingsCopy72;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get settingsCopy73;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter a device name.'**
  String get settingsCopy74;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the device name. Try again.'**
  String get settingsCopy75;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Device renamed to {name}.'**
  String settingsCopy76(String name);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'No devices paired yet. Pair a Mac to see it here.'**
  String get settingsCopy77;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your devices.'**
  String get settingsCopy78;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get settingsCopy79;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get settingsCopy80;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get settingsCopy81;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Sign out this device?'**
  String get settingsCopy82;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'We\'ll sign «{name}» out of your LifeOS account right away.'**
  String settingsCopy83(String name);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'{name} signed out.'**
  String settingsCopy84(String name);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign «{name}» out. Try again.'**
  String settingsCopy85(String name);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Mac'**
  String get settingsCopy86;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'iPhone / iPad'**
  String get settingsCopy87;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Android device'**
  String get settingsCopy88;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Windows device'**
  String get settingsCopy89;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get settingsCopy90;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Export your data'**
  String get settingsCopy91;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Save a JSON copy of everything in your account.'**
  String get settingsCopy92;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'About {size} · {records} records'**
  String settingsCopy93(String size, String records);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Preparing your export…'**
  String get settingsCopy94;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Your copy is ready'**
  String get settingsCopy95;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'We saved a copy of your data to {valueText}'**
  String settingsCopy96(String valueText);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get settingsCopy97;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get settingsCopy98;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the share sheet. Try again.'**
  String get settingsCopy99;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t export your data. Try again.'**
  String get settingsCopy100;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Your export includes {records} records in one JSON file.'**
  String settingsCopy101(String records);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get settingsCopy102;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Review what Laya remembers and pin, edit or delete it.'**
  String get settingsCopy103;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'{countText} memories'**
  String settingsCopy104(String countText);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Version {valueText}'**
  String settingsCopy105(String valueText);

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'LifeOS keeps your day anchored to one meaningful Highlight.'**
  String get settingsCopy106;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete account forever'**
  String get settingsCopy107;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Permanently deletes your account and every record linked to it.'**
  String get settingsCopy108;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account and all of your data. It can\'t be undone.'**
  String get settingsCopy109;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Delete account forever'**
  String get settingsCopy110;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Deleting…'**
  String get settingsCopy111;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t delete your account. Try again.'**
  String get settingsCopy112;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t finish that action.'**
  String get settingsCopy113;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get settingsCopy114;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline — showing your saved settings. Changes sync when you reconnect.'**
  String get settingsCopy115;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your settings. Try again.'**
  String get settingsCopy116;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'That device no longer exists.'**
  String get settingsCopy117;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'You can\'t sign out the device you\'re using right now.'**
  String get settingsCopy118;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid device name.'**
  String get settingsCopy119;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'Grace Mode isn\'t available on your server yet.'**
  String get settingsCopy120;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'This connector isn\'t configured on your server yet.'**
  String get settingsCopy121;

  /// Migrated feature copy (SettingsStrings).
  ///
  /// In en, this message translates to:
  /// **'An export is already being prepared. Try again in a moment.'**
  String get settingsCopy122;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'This month in memories'**
  String get filmstripCopy1;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'This week in memories'**
  String get filmstripCopy2;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get filmstripCopy3;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get filmstripCopy4;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'No memories yet. Close each day with one sentence — they gather here.'**
  String get filmstripCopy5;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'No memories yet. Close each day with one sentence — they gather here.'**
  String get filmstripCopy6;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Add today\'s memory'**
  String get filmstripCopy7;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Showing your saved month.'**
  String get filmstripCopy8;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Showing your saved week.'**
  String get filmstripCopy9;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'The month didn\'t load.'**
  String get filmstripCopy10;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'The week didn\'t load.'**
  String get filmstripCopy11;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get filmstripCopy12;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get filmstripCopy13;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get filmstripCopy14;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'No memory for this day.'**
  String get filmstripCopy15;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get filmstripCopy16;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get filmstripCopy17;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'{label} {valueText} of 5'**
  String filmstripCopy18(String label, String valueText);

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Photo attached'**
  String get filmstripCopy19;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Memory photo'**
  String get filmstripCopy20;

  /// Migrated feature copy (FilmstripStrings).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get filmstripCopy21;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Next · {name} in {time}'**
  String prayerCopy1(String name, String time);

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'{name} is now'**
  String prayerCopy2(String name);

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Today\'s prayer times'**
  String get prayerCopy3;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Hide prayer times'**
  String get prayerCopy4;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get prayerCopy5;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get prayerCopy6;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get prayerCopy7;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'{name}, {time}, {status}'**
  String prayerCopy8(String name, String time, String status);

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get prayerCopy9;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Search cities'**
  String get prayerCopy10;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get prayerCopy11;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get prayerCopy12;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'No cities match your search.'**
  String get prayerCopy13;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that city. Try again.'**
  String get prayerCopy14;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get prayerCopy15;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Egyptian General Authority'**
  String get prayerCopy16;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'ISNA — North America'**
  String get prayerCopy17;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get prayerCopy18;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura'**
  String get prayerCopy19;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Your city stays on this device unless you allow prayer pauses in Settings.'**
  String get prayerCopy20;

  /// Migrated feature copy (PrayerStrings).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that method. Try again.'**
  String get prayerCopy21;

  /// No description provided for @settingsClickupConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect ClickUp'**
  String get settingsClickupConnectTitle;

  /// No description provided for @settingsClickupConnectIntro.
  ///
  /// In en, this message translates to:
  /// **'Paste a ClickUp personal API token to sync your workspace tasks. In ClickUp, open Settings → Apps → Generate API token.'**
  String get settingsClickupConnectIntro;

  /// No description provided for @settingsClickupTokenLabel.
  ///
  /// In en, this message translates to:
  /// **'Personal API token'**
  String get settingsClickupTokenLabel;

  /// No description provided for @settingsClickupTokenHelper.
  ///
  /// In en, this message translates to:
  /// **'Encrypted on your server and never shown again.'**
  String get settingsClickupTokenHelper;

  /// No description provided for @settingsClickupTokenRequired.
  ///
  /// In en, this message translates to:
  /// **'Paste your ClickUp API token first.'**
  String get settingsClickupTokenRequired;

  /// No description provided for @settingsClickupDiscoverCta.
  ///
  /// In en, this message translates to:
  /// **'Find workspaces'**
  String get settingsClickupDiscoverCta;

  /// No description provided for @settingsClickupDiscoverFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read your ClickUp workspaces. Check the token and try again.'**
  String get settingsClickupDiscoverFailed;

  /// No description provided for @settingsClickupNoTeams.
  ///
  /// In en, this message translates to:
  /// **'No ClickUp workspaces were found for this token.'**
  String get settingsClickupNoTeams;

  /// No description provided for @settingsClickupSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose what to sync'**
  String get settingsClickupSelectTitle;

  /// No description provided for @settingsClickupTeamLabel.
  ///
  /// In en, this message translates to:
  /// **'Workspace'**
  String get settingsClickupTeamLabel;

  /// No description provided for @settingsClickupListsLabel.
  ///
  /// In en, this message translates to:
  /// **'Lists to sync'**
  String get settingsClickupListsLabel;

  /// No description provided for @settingsClickupNoLists.
  ///
  /// In en, this message translates to:
  /// **'This workspace has no lists to sync.'**
  String get settingsClickupNoLists;

  /// No description provided for @settingsClickupListsRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one list.'**
  String get settingsClickupListsRequired;

  /// No description provided for @settingsClickupTagLabel.
  ///
  /// In en, this message translates to:
  /// **'Where should these tasks appear?'**
  String get settingsClickupTagLabel;

  /// No description provided for @settingsClickupPillarLabel.
  ///
  /// In en, this message translates to:
  /// **'Life pillar'**
  String get settingsClickupPillarLabel;

  /// No description provided for @settingsClickupConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect ClickUp. Try again in a moment.'**
  String get settingsClickupConnectFailed;

  /// No description provided for @settingsClickupConnectedSnack.
  ///
  /// In en, this message translates to:
  /// **'ClickUp connected.'**
  String get settingsClickupConnectedSnack;

  /// No description provided for @settingsClickupBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get settingsClickupBack;

  /// No description provided for @settingsConnectorAdd.
  ///
  /// In en, this message translates to:
  /// **'Add connection'**
  String get settingsConnectorAdd;

  /// No description provided for @settingsConnectorRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh connection status'**
  String get settingsConnectorRefresh;

  /// No description provided for @settingsConnectorSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get settingsConnectorSyncNow;

  /// No description provided for @settingsConnectorSynced.
  ///
  /// In en, this message translates to:
  /// **'ClickUp synced.'**
  String get settingsConnectorSynced;

  /// No description provided for @settingsConnectorSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync ClickUp. Try again.'**
  String get settingsConnectorSyncFailed;

  /// No description provided for @settingsGoogleConnectWaiting.
  ///
  /// In en, this message translates to:
  /// **'Finish signing in with Google in your browser. This closes automatically when the account is connected.'**
  String get settingsGoogleConnectWaiting;

  /// No description provided for @settingsGoogleConnectLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the browser. Copy this link and open it manually.'**
  String get settingsGoogleConnectLaunchFailed;

  /// No description provided for @settingsGoogleConnectSuccess.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar connected.'**
  String get settingsGoogleConnectSuccess;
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
