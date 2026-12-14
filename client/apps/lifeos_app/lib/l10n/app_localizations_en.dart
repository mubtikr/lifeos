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

  @override
  String get onboardingEmptyTitle => 'Let\'s excavate.';

  @override
  String get onboardingEmptyMessage =>
      'Three quiet stages: your stakes, your reality, your season. You can pause at any point — your answers stay on this device.';

  @override
  String get onboardingBegin => 'Begin Stage 1';

  @override
  String onboardingProgress(int stage) {
    return 'Stage $stage of 3';
  }

  @override
  String get onboardingStage1Title => 'Stakes & identity';

  @override
  String get onboardingStage1Subtitle =>
      'Start with the Tuesday you refuse to live, then the ordinary Tuesday you want.';

  @override
  String get onboardingAntiVisionLabel => 'Anti-Vision: the unlived Tuesday';

  @override
  String get onboardingAntiVisionHint =>
      'Five years from now, if nothing changes — what does that Tuesday look like?';

  @override
  String get onboardingVisionTitle => 'Your 3-Year Vision, pillar by pillar';

  @override
  String get onboardingVisionHint =>
      'Describe an ordinary Tuesday in each pillar.';

  @override
  String get onboardingStatementsTitle => 'Identity statements';

  @override
  String get onboardingStatementHint =>
      'I am an engineer who ships verified code before consuming feeds';

  @override
  String get onboardingAddStatement => 'Add another statement';

  @override
  String get onboardingRemove => 'Remove';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingStage2Title => 'Reality audit';

  @override
  String get onboardingStage2Subtitle =>
      'Your week, honestly. This is what makes the plan winnable.';

  @override
  String get onboardingSleepHours => 'Sleep (hours/week)';

  @override
  String get onboardingJobHours => 'Fixed job (hours/week)';

  @override
  String get onboardingCommuteHours => 'Commute (hours/week)';

  @override
  String get onboardingBaselineHours => 'Baseline physiology (hours/week)';

  @override
  String get onboardingNonNegotiableHours =>
      'Non-negotiable anchored hours/week';

  @override
  String get onboardingHealthBaseline => 'Health baseline';

  @override
  String get onboardingHealthBaselineHint =>
      'Conditions, injuries, energy notes';

  @override
  String get onboardingFixedJobSchedule => 'Fixed job schedule';

  @override
  String get onboardingFixedJobScheduleHint => 'e.g. Sun–Thu 09:00–18:00';

  @override
  String get onboardingNonNegotiablesTitle => 'Non-negotiables';

  @override
  String get onboardingNonNegotiablesHint =>
      'Fajr in jamaa, Friday family lunch…';

  @override
  String get onboardingChronotypeTitle => 'When is your sharpest deep work?';

  @override
  String get onboardingChronotypePostFajr => 'Post-Fajr / morning';

  @override
  String get onboardingChronotypeMidMorning => 'Late morning / midday';

  @override
  String get onboardingChronotypeEvening => 'Evening, after Isha';

  @override
  String get onboardingFloorsTitle => 'Weekly pillar floors';

  @override
  String get onboardingFloorsHint =>
      'The minimum each pillar needs so it does not decay.';

  @override
  String get onboardingPillarDeen => 'Deen';

  @override
  String get onboardingPillarBusiness => 'Business & mission';

  @override
  String get onboardingPillarCareer => 'Career & income';

  @override
  String get onboardingPillarHealth => 'Health & energy';

  @override
  String get onboardingPillarFinance => 'Finance';

  @override
  String get onboardingPillarFamily => 'Family & kinship';

  @override
  String get onboardingPillarGrowth => 'Knowledge & growth';

  @override
  String get onboardingHoursSuffix => 'h';

  @override
  String get onboardingSaveReality => 'Save my reality';

  @override
  String get onboardingStage3Title => 'Active season';

  @override
  String get onboardingStage3Subtitle =>
      'One dominant season, one to three fights, and at most two starter habits.';

  @override
  String get onboardingSeasonLabel => 'Name this season';

  @override
  String get onboardingSeasonHint => 'e.g. Seed Capitalisation Sprint';

  @override
  String get onboardingBossFightsTitle => 'Boss Fights (1–3)';

  @override
  String get onboardingBossFightTitle => 'Outcome';

  @override
  String get onboardingBossFightPillar => 'Pillar';

  @override
  String get onboardingAddBossFight => 'Add a Boss Fight';

  @override
  String get onboardingStarterHabitsTitle => 'Starter micro-habits';

  @override
  String get onboardingStarterHabitTitle => 'Habit';

  @override
  String get onboardingAddStarterHabit => 'Add a starter habit';

  @override
  String get onboardingCapacityCap =>
      'Capacity Cap: two starter habits at most, so your first weeks stay winnable.';

  @override
  String get onboardingFinish => 'Enter my season';

  @override
  String get onboardingDeficitTitle => 'Your week is over-constrained.';

  @override
  String onboardingDeficit(String requested, String available, String deficit) {
    return 'Your pillars ask for $requested hours, but your audited week holds $available free hours — a gap of $deficit hours. Lower a floor, or retake your reality audit.';
  }

  @override
  String get onboardingNetwork =>
      'You appear to be offline. Your answers are saved on this device; retry when you are connected.';

  @override
  String get onboardingServerRejected =>
      'The server could not save this stage. Check the fields and try again.';

  @override
  String get onboardingSubmitError =>
      'We couldn\'t save this stage. Try again.';

  @override
  String get onboardingFieldRequired => 'This field is required.';

  @override
  String get onboardingHoursInvalid => 'Enter hours as a number, e.g. 6.5.';

  @override
  String get onboardingSeasonRequired => 'Name the season to continue.';

  @override
  String get onboardingFightTitleRequired => 'Give the outcome a title.';

  @override
  String get onboardingOffline =>
      'Saved on this device. It will sync when you\'re back online.';

  @override
  String get onboardingErrorTitle => 'Something interrupted us.';

  @override
  String get onboardingLoadError => 'We couldn\'t open your draft. Try again.';

  @override
  String get onboardingStage1Incomplete =>
      'Fill the Anti-Vision, all seven pillars, and one statement.';

  @override
  String get onboardingHabitCapReached => 'Two starter habits is the cap.';

  @override
  String get onboardingFightCapReached => 'Three Boss Fights is the cap.';

  @override
  String get horizonTitle => 'Temporal horizon';

  @override
  String get horizonEmptyTitle => 'Light up your horizon.';

  @override
  String get horizonEmptyMessage =>
      'Pick your city once — prayer times are then calculated entirely on this device, even fully offline.';

  @override
  String get horizonChooseCity => 'Choose city';

  @override
  String get horizonCityPickerTitle => 'Your city';

  @override
  String get horizonOfflineBanner =>
      'Computed on this device. No connection needed.';

  @override
  String get horizonErrorTitle => 'Prayer times could not be calculated.';

  @override
  String get horizonErrorPolar =>
      'The sun does not reach the required twilight angle here today.';

  @override
  String get horizonErrorGeneric => 'Something interrupted the calculation.';

  @override
  String get horizonChangeCity => 'Change city';

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerJumuah => 'Jumu\'ah';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get prayerSleep => 'Sleep';

  @override
  String get youAreHere => 'You are here';

  @override
  String get ramadanSchedule => 'Ramadan schedule';

  @override
  String awakeLeft(String time) {
    return '$time awake left';
  }
}
