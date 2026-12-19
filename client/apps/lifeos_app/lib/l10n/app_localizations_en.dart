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
  String get pairingErrorTitle => 'We couldn\'t start pairing.';

  @override
  String pairingExpiresIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Expires in ${seconds}s',
      one: 'Expires in 1s',
    );
    return '$_temp0';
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
      'Scan the QR code shown on your Mac to sign it in.';

  @override
  String get macSignInTitle => 'Sign in with your phone';

  @override
  String get macSignInSubtitle =>
      'Open LifeOS on your phone, tap Pair a Mac, and scan this code.';

  @override
  String get macSignInNewCode => 'New code';

  @override
  String get macSignInOffline =>
      'No connection. The code refreshes automatically when you\'re back online.';

  @override
  String get macSignInErrorTitle => 'We couldn\'t start pairing.';

  @override
  String get macSignInErrorMessage => 'Check your connection and try again.';

  @override
  String macSignInConnected(String deviceName) {
    return 'Connected to $deviceName';
  }

  @override
  String get scannerHint => 'Point your phone at the QR code on your Mac.';

  @override
  String get scannerStarting => 'Starting camera…';

  @override
  String get scannerPermissionTitle => 'Camera access is needed';

  @override
  String get scannerPermissionMessage =>
      'LifeOS needs camera access to scan the pairing code.';

  @override
  String get scannerInvalidTitle => 'This code expired or was already used.';

  @override
  String get scannerInvalidMessage => 'Ask your Mac to show a new code.';

  @override
  String get scannerWrongServerTitle =>
      'That code is for a different LifeOS server.';

  @override
  String get scannerWrongServerMessage =>
      'Make sure both devices use the same server, then try again.';

  @override
  String get scannerOffline => 'You\'re offline. Scanning needs a connection.';

  @override
  String get confirmPairingTitle => 'Sign in this Mac?';

  @override
  String confirmPairingBody(String deviceName) {
    return 'This will sign in \'$deviceName\' to your LifeOS account.';
  }

  @override
  String confirmPairingAccount(String email) {
    return 'Account: $email';
  }

  @override
  String get confirmPairingWarning =>
      'Only confirm if this is the Mac in front of you.';

  @override
  String get confirmPairingConfirm => 'Sign in Mac';

  @override
  String get confirmPairingCancel => 'Cancel';

  @override
  String get pairingConnectedTitle => 'Mac connected';

  @override
  String pairingConnectedBody(String deviceName) {
    return '$deviceName is now signed in to your LifeOS account.';
  }

  @override
  String get pairingFailedMessage =>
      'Pairing failed. The code may have expired.';

  @override
  String get devicesTitle => 'Devices';

  @override
  String get devicesEmptyMessage =>
      'No devices yet. Pair a Mac to see it here.';

  @override
  String get devicesErrorTitle => 'We couldn\'t load your devices.';

  @override
  String get devicesRevoked => 'Signed out';

  @override
  String get devicesActive => 'Active';

  @override
  String get devicesRevokeAction => 'Sign out';

  @override
  String get devicesRevokeTitle => 'Sign out this device?';

  @override
  String devicesRevokeBody(String deviceName) {
    return 'This will sign \'$deviceName\' out of your LifeOS account immediately.';
  }

  @override
  String devicesRevokedSnack(String deviceName) {
    return '$deviceName signed out.';
  }

  @override
  String get devicesRevokeFailed =>
      'We couldn\'t sign that device out. Try again.';

  @override
  String get devicePlatformMac => 'Mac';

  @override
  String get devicePlatformIos => 'iPhone / iPad';

  @override
  String get devicePlatformAndroid => 'Android';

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
  String get onboardingCompleteFailed =>
      'Your season is saved, but we couldn\'t confirm completion. Try again to finish.';

  @override
  String get onboardingCompleteRetry => 'Try again';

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

  @override
  String get tabToday => 'Today';

  @override
  String get tabHorizon => 'Horizon';

  @override
  String get tabPulse => 'Pulse';

  @override
  String get tabFutureSelf => 'Future Self';

  @override
  String get heroEmptyMessage =>
      'Your day is open. Choose one thing worth 60–90 minutes.';

  @override
  String get heroPlanToday => 'Plan today';

  @override
  String get heroProgressLabel => 'Highlight window';

  @override
  String get triageBannerTitle => 'Pending triage';

  @override
  String get pillsTitle => 'Micro-habits & anchors';

  @override
  String get todayOfflineNote =>
      'Showing your saved day. It syncs when you\'re back online.';

  @override
  String get todayErrorMessage => 'We couldn\'t load your day. Try again.';

  @override
  String get quickCaptureTitle => 'Quick capture';

  @override
  String get quickCaptureMemory => 'Add memory moment';

  @override
  String get quickCaptureExpense => 'Log expense';

  @override
  String get quickCaptureLaser => 'Start laser session';

  @override
  String get quickCaptureVoice => 'Voice note';

  @override
  String get quickCaptureComingSoon => 'Arrives with its module';

  @override
  String get ritualMorningTitle => 'Morning Highlight';

  @override
  String get ritualHighlightQuestion => 'What\'s today\'s Highlight?';

  @override
  String get ritualHighlightHint => 'One thing, 60–90 minutes.';

  @override
  String get ritualCategoryUrgency => 'Urgency';

  @override
  String get ritualCategoryUrgencyDetail =>
      'High-consequence debt that can\'t wait';

  @override
  String get ritualCategorySatisfaction => 'Satisfaction';

  @override
  String get ritualCategorySatisfactionDetail => 'Mission work that compounds';

  @override
  String get ritualCategoryJoy => 'Joy';

  @override
  String get ritualCategoryJoyDetail => 'Rest, people, play';

  @override
  String get ritualContinue => 'Continue';

  @override
  String get ritualBack => 'Back';

  @override
  String get ritualSlotTitle => 'Pick your window';

  @override
  String get ritualSlotSubtitle => '60–90 minutes between prayer anchors';

  @override
  String get ritualSlotEmpty =>
      'Prayer times aren\'t ready yet — you can lock without a window.';

  @override
  String get ritualConfirmTitle => 'Lock it in';

  @override
  String get ritualLockCta => 'Lock today\'s Highlight';

  @override
  String get ritualLockedTitle => 'Today\'s Highlight is locked.';

  @override
  String get ritualOfflineNote =>
      'Saved on this device. It locks when you\'re back online.';

  @override
  String get ritualErrorNote => 'We couldn\'t lock this right now. Try again.';

  @override
  String get eveningTitle => 'Close the day';

  @override
  String get eveningOutcomeQuestion => 'Did today\'s Highlight happen?';

  @override
  String get eveningOutcomeYes => 'Yes';

  @override
  String get eveningOutcomePartial => 'Partly';

  @override
  String get eveningOutcomeNo => 'No';

  @override
  String get eveningBlockersTitle => 'What got in the way?';

  @override
  String get blockerLowEnergy => 'Low energy';

  @override
  String get blockerUnplannedWork => 'Unplanned work';

  @override
  String get blockerDistraction => 'Distraction';

  @override
  String get eveningFeelingsTitle => 'How did it feel?';

  @override
  String get eveningEnergy => 'Energy';

  @override
  String get eveningFocus => 'Focus';

  @override
  String get eveningMemoryTitle =>
      'What is the 1 thing you want to remember today?';

  @override
  String get eveningMemoryHint => 'One sentence is enough.';

  @override
  String get eveningPhotoAdd => 'Add photo (optional)';

  @override
  String get eveningPhotoRemove => 'Remove photo';

  @override
  String get eveningPhotoFailed =>
      'Photo didn\'t upload — your memory is saved without it.';

  @override
  String get eveningCloseCta => 'Close the day';

  @override
  String get eveningDoneTitle => 'Day closed.';

  @override
  String get eveningDoneMessage => 'Your memory joined this week\'s filmstrip.';

  @override
  String get eveningConflictNote =>
      'This day was updated on another device. Showing the latest.';

  @override
  String get eveningOfflineNote =>
      'Saved on this device. It syncs when you\'re back online.';

  @override
  String get eveningErrorNote => 'We couldn\'t close the day. Try again.';

  @override
  String get filmstripTitle => 'This week in memories';

  @override
  String get filmstripEmptyMessage =>
      'No memories yet. Close each day with one sentence — they gather here.';

  @override
  String get filmstripOffline => 'Showing your saved week.';

  @override
  String get filmstripErrorTitle => 'The week didn\'t load.';

  @override
  String get filmstripErrorMessage => 'Try again in a moment.';

  @override
  String get minuteShort => 'min';

  @override
  String get macSignInExpired =>
      'This code expired. Tap New code to show a fresh one.';

  @override
  String get pairingDone => 'Done';

  @override
  String get horizonTabEmptyTitle => 'Your Horizon is empty';

  @override
  String get horizonTabEmptyMessage =>
      'Connect Google Calendar or allow calendar access to see busy blocks, prayer anchors and your Highlight on one timeline.';

  @override
  String get horizonConnectCta => 'Connect a calendar';

  @override
  String get horizonConnectTitle => 'Connect a calendar';

  @override
  String get horizonGoogleConnect => 'Connect Google Calendar';

  @override
  String get horizonGoogleConnected => 'Google Calendar connected';

  @override
  String get horizonGoogleNotConnected => 'Google Calendar not connected';

  @override
  String get horizonGoogleConnectFailed =>
      'We couldn\'t start the Google connection. Try again.';

  @override
  String get horizonAppleAllow => 'Allow Apple Calendar';

  @override
  String get horizonAppleAllowed => 'Apple Calendar allowed';

  @override
  String get horizonAppleUnavailable =>
      'Apple Calendar is available on iPhone and Mac.';

  @override
  String get horizonAppleDenied =>
      'Calendar access is denied. Allow it in Settings to sync events.';

  @override
  String get horizonTabErrorTitle => 'Horizon couldn\'t load';

  @override
  String get horizonTabErrorMessage =>
      'We couldn\'t reach your calendars just now. Your cached plan is safe.';

  @override
  String get horizonTimelineTitle => 'Today\'s timeline';

  @override
  String get horizonTimelineEmpty => 'No blocks on the timeline yet.';

  @override
  String get horizonPrayerAnchors => 'Prayer anchors';

  @override
  String get horizonHighlightTitle => 'Today\'s Highlight';

  @override
  String get horizonNoHighlight => 'No Highlight locked yet.';

  @override
  String get horizonBusyBlocks => 'Busy blocks';

  @override
  String get horizonNoBusy => 'No busy blocks in this window.';

  @override
  String get horizonWorkQueue => 'Work';

  @override
  String get horizonPrivateQueue => 'Private';

  @override
  String get horizonQueueEmpty => 'No ClickUp tasks in this queue.';

  @override
  String get horizonClose => 'Close';

  @override
  String get horizonBusyBlock => 'Busy';

  @override
  String get horizonOwnedEvent => 'LifeOS block';

  @override
  String get horizonExternalEvent => 'External';

  @override
  String get horizonConnectedPill => 'Synced';

  @override
  String get horizonNotConnectedPill => 'Not connected';

  @override
  String get horizonPrayerUnset =>
      'Choose your city on Today to add prayer anchors.';

  @override
  String get pulseHubTitle => 'Life Modules';

  @override
  String get pulseHubSubtitle => 'Every module you record into, two taps away.';

  @override
  String get pulseFinanceTitle => 'Finance';

  @override
  String get pulseFinanceSubtitle => 'Wallets, cashflow & triage';

  @override
  String get pulseHealthTitle => 'Health & Habits';

  @override
  String get pulseHealthSubtitle => 'Habits, readiness & labs';

  @override
  String get pulseDeenTitle => 'Deen & Relations';

  @override
  String get pulseDeenSubtitle => 'Prayer, adhkar & family cadence';

  @override
  String get pulseKnowledgeTitle => 'Knowledge Library';

  @override
  String get pulseKnowledgeSubtitle => 'Owned books, subscriptions & search';

  @override
  String get pulseWarRoomTitle => 'Strategy War Room';

  @override
  String get pulseWarRoomSubtitle => 'Weekly review, goal tree & supervisor';

  @override
  String get pulseBack => 'Back';

  @override
  String get menubarTitle => 'Focus';

  @override
  String get menubarEmptyTitle => 'Plan today\'s Highlight';

  @override
  String get menubarEmptyMessage =>
      'Pick one 60–90 minute mission to anchor the day.';

  @override
  String get menubarEmptyCta => 'Plan today\'s Highlight';

  @override
  String get menubarHighlightLabel => 'Today\'s Highlight';

  @override
  String menubarLaserActive(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Laser Mode · ${minutes}m',
      one: 'Laser Mode · 1m',
      zero: 'Laser Mode · 0m',
    );
    return '$_temp0';
  }

  @override
  String get menubarLaserIdle => 'Laser Mode is off';

  @override
  String get menubarStartLaser => 'Start Laser';

  @override
  String get menubarPauseLaser => 'Pause Laser';

  @override
  String get menubarBreakdownTitle => 'Focus today';

  @override
  String get menubarDeepWork => 'Deep Work';

  @override
  String get menubarWorkMaintenance => 'Work Maintenance';

  @override
  String get menubarDrift => 'Drift';

  @override
  String menubarMinutes(int value) {
    String _temp0 = intl.Intl.pluralLogic(
      value,
      locale: localeName,
      other: '${value}m',
      one: '1m',
      zero: '0m',
    );
    return '$_temp0';
  }

  @override
  String get menubarQuickCaptureTitle => 'Quick capture';

  @override
  String get menubarHotkeyHintSemantics =>
      'Global quick capture shortcut: Command Shift Space';

  @override
  String get menubarCaptureExpense => 'Expense';

  @override
  String get menubarCaptureTask => 'Task';

  @override
  String get menubarCaptureIdea => 'Idea';

  @override
  String get menubarCaptureBookQuote => 'Book Quote';

  @override
  String get menubarComingSoon => 'Arrives with its module';

  @override
  String get menubarBlockerTitle => 'Distraction Blocker';

  @override
  String get menubarBlockerReason => 'Arrives with macOS Shielding';

  @override
  String menubarOfflinePending(int pending) {
    String _temp0 = intl.Intl.pluralLogic(
      pending,
      locale: localeName,
      other: 'Offline — buffering locally, $pending sessions pending',
      one: 'Offline — buffering locally, 1 session pending',
      zero: 'Offline — buffering locally, 0 sessions pending',
    );
    return '$_temp0';
  }

  @override
  String get menubarOfflineBody =>
      'Sessions sync automatically when the network returns.';

  @override
  String get menubarErrorTitle => 'Something went wrong';

  @override
  String get menubarErrorMessage => 'Couldn\'t load your focus breakdown.';

  @override
  String get menubarRetry => 'Retry';

  @override
  String get menubarRefreshingNote => 'Updates every minute';

  @override
  String get supervisorSheetTitle => 'Schedule proposals';

  @override
  String supervisorProposalPosition(int index, int total) {
    return '$index of $total';
  }

  @override
  String get supervisorApproveAndAdd => 'Approve & Add to Calendar';

  @override
  String get supervisorShiftTime => 'Shift Time';

  @override
  String get supervisorApprove => 'Approve';

  @override
  String get supervisorShiftShort => 'Shift';

  @override
  String get supervisorDismiss => 'Dismiss';

  @override
  String get supervisorClose => 'Close';

  @override
  String get supervisorActionFailed =>
      'That action didn’t go through. Try again.';

  @override
  String get supervisorLoadingCaption => 'Loading schedule proposals…';

  @override
  String get supervisorEmptyTitle => 'No schedule proposals right now';

  @override
  String get supervisorEmptyMessage =>
      'The Supervisor proposes times when your actions need a slot — nothing is waiting on you.';

  @override
  String get supervisorRebalanceCta => 'Rebalance my day';

  @override
  String get supervisorRebalanceQuick => '1-tap Rebalance';

  @override
  String get supervisorRebalancePlanTitle => 'Day Rebalance Plan';

  @override
  String get supervisorRebalanceNone =>
      'Nothing to rebalance — today still fits.';

  @override
  String get supervisorRebalanceTriggeredDefault =>
      'A collision or low energy moved today’s blocks.';

  @override
  String get supervisorRebalanceShiftHint =>
      'Approve a shifted slot to add it to your calendar.';

  @override
  String get supervisorRebalanceFailed =>
      'Rebalance couldn’t run right now. Try again.';

  @override
  String get supervisorBackToProposals => 'Back to proposals';

  @override
  String get supervisorOfflineBanner =>
      'Showing cached proposals — you’re offline';

  @override
  String get supervisorErrorTitle => 'Couldn’t load proposals';

  @override
  String get supervisorErrorMessage =>
      'Your schedule proposals didn’t load. Your calendar is unchanged — try again.';

  @override
  String get supervisorRetry => 'Retry';

  @override
  String supervisorSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count schedule proposals to review',
      one: '1 schedule proposal to review',
      zero: '0 schedule proposals to review',
    );
    return '$_temp0';
  }

  @override
  String get supervisorReviewInToday => 'Review in Today';

  @override
  String get supervisorQueueTitle => 'Supervisor Schedule Queue';

  @override
  String get supervisorQueueEmpty => 'Queue clear — the Supervisor is quiet.';

  @override
  String get supervisorCanvasProposedLabel => 'Proposed slots';

  @override
  String get supervisorCanvasApprovedSemantics => 'Added to calendar';

  @override
  String get supervisorCanvasPendingSemantics => 'Pending approval';

  @override
  String get supervisorRationaleDeepCreative =>
      'Chosen in a deep-focus window — your clearest energy of the day.';

  @override
  String get supervisorRationaleOperationalWork =>
      'Chosen in a steady work window for quick operational tasks.';

  @override
  String get supervisorRationaleLightAdmin =>
      'Chosen in a light admin window that needs little focus.';

  @override
  String get supervisorRationalePhysicalErrand =>
      'Chosen in a low-energy afternoon gap — ideal for errands.';

  @override
  String get supervisorRationaleSocialRelational =>
      'Chosen in an evening window that fits family and connection.';

  @override
  String get supervisorRationaleFallback =>
      'Suggested in your next free focus window.';

  @override
  String durationHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
      zero: '0 hours',
    );
    return '$_temp0';
  }

  @override
  String durationMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
      zero: '0 minutes',
    );
    return '$_temp0';
  }

  @override
  String durationJoin(String first, String second) {
    return '$first $second';
  }

  @override
  String relativeDate(String kind, String date) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'today': 'Today',
        'yesterday': 'Yesterday',
        'tomorrow': 'Tomorrow',
        'other': '$date',
      },
    );
    return '$_temp0';
  }

  @override
  String listJoinLast(String head, String last) {
    return '$head and $last';
  }

  @override
  String get serverErrorGeneric =>
      'We couldn\'t complete that request. Try again.';

  @override
  String get serverErrorInvalidRequest =>
      'Check the details you entered and try again.';

  @override
  String get menubarWindowTitle => 'LifeOS Focus';

  @override
  String get driftBannerWindowTitle => 'LifeOS Drift Interceptor';

  @override
  String get firstRunErrorBody =>
      'We couldn\'t save your preferences. Defaults stay active and you can change them later.';

  @override
  String get pairIntentHint =>
      'Sign in first, then scan the code shown on your Mac.';

  @override
  String get busySignIn => 'Signing in…';

  @override
  String get busySignUp => 'Creating account…';

  @override
  String get authGenericError => 'Something went wrong. Try again.';

  @override
  String get resetResend => 'Resend code';

  @override
  String resetResendIn(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Resend in ${seconds}s',
      one: 'Resend in 1s',
    );
    return '$_temp0';
  }

  @override
  String get resetChangeEmail => 'Change';

  @override
  String get resetBusySending => 'Sending code…';

  @override
  String get resetBusySaving => 'Saving…';

  @override
  String get resetSuccess =>
      'Password updated. Sign in with your new password.';

  @override
  String get scannerRetryAnother => 'Retry';

  @override
  String get pairingFailedTitle => 'We couldn\'t pair this Mac.';

  @override
  String get macSignInHelp =>
      'No phone nearby? Sign in on any phone with your email, then choose Pair a Mac.';

  @override
  String get macSignInQrLabel => 'Pairing QR code';

  @override
  String get macSignInExpiredPlaceholder => 'QR code expired';

  @override
  String get confirmPairingBusy => 'Signing in…';

  @override
  String onboardingStepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingStage1Step1Title => 'The Tuesday you refuse to live';

  @override
  String get onboardingStage1Step1Hint =>
      'Five years from now, if nothing changes — picture an ordinary Tuesday.';

  @override
  String get onboardingStage1Step2Title =>
      'The Tuesday you want in three years';

  @override
  String get onboardingStage1Step2Hint =>
      'One honest line for each of the seven pillars.';

  @override
  String get onboardingStage1Step3Title => 'Who are you becoming?';

  @override
  String get onboardingStage1Step3Hint =>
      'Write one identity statement in the present tense.';

  @override
  String get onboardingStage2Step1Title => 'Where do your week’s hours go?';

  @override
  String get onboardingStage2Step1Hint =>
      'Your honest weekly average, in hours.';

  @override
  String get onboardingStage2Step2Title => 'Your body and your anchors';

  @override
  String get onboardingStage2Step2Hint =>
      'What your health needs, and what your week will not negotiate.';

  @override
  String get onboardingStage2Step3Title => 'When is your mind sharpest?';

  @override
  String get onboardingStage2Step3Hint =>
      'Pick the window that protects your deepest work.';

  @override
  String get onboardingStage2Step4Title => 'The floor each pillar needs';

  @override
  String get onboardingStage2Step4Hint =>
      'Set the weekly minimum so no pillar quietly decays.';

  @override
  String get onboardingStage3Step1Title => 'Which season are you entering?';

  @override
  String get onboardingStage3Step1Hint =>
      'A word or a short phrase that captures the next chapter.';

  @override
  String get onboardingStage3Step2Title => 'Your 1–3 Boss Fights';

  @override
  String get onboardingStage3Step2Hint =>
      'One-month outcomes that would make this season a win.';

  @override
  String get onboardingStage3Step3Title => 'Your first small habits';

  @override
  String get onboardingStage3Step3Hint =>
      'At most two starter habits, so the first weeks stay winnable.';

  @override
  String get pulseShortcutsTitle => 'Shortcuts setup';

  @override
  String get pulseShortcutsSubtitle =>
      'Apple Shortcuts and calendar automations';

  @override
  String pulseNextPrayerStatus(String prayer, String clock) {
    return 'Next: $prayer · $clock';
  }

  @override
  String pulsePendingProposals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count proposals waiting for you',
      one: '1 proposal waiting for you',
    );
    return '$_temp0';
  }

  @override
  String get pulseStatusLabel => 'Status';

  @override
  String get pulseMoreTitle => 'More';

  @override
  String get pulseMoreSettings => 'Settings';

  @override
  String get pulseMoreSettingsSubtitle =>
      'Appearance, language, account & data';

  @override
  String get pulseMoreMemory => 'AI Memory';

  @override
  String get pulseMoreMemorySubtitle => 'Facts LifeOS remembers about you';

  @override
  String get pulseMoreDevices => 'Devices & Pairing';

  @override
  String get pulseMoreDevicesScanSubtitle => 'Pair a Mac by scanning a code';

  @override
  String get pulseMoreDevicesManageSubtitle =>
      'Manage paired devices in Settings';

  @override
  String get pulseMoreShortcutsSubtitle =>
      'Siri, Shortcuts and calendar automations';

  @override
  String get pulseMoreGrace => 'Grace / Rest Mode';

  @override
  String get pulseMoreGraceSubtitle => 'Manage your rest mode in Settings';

  @override
  String get pulseMoreHelp => 'Help & About';

  @override
  String get pulseMoreHelpSubtitle => 'App info, version and support';

  @override
  String get pulseAboutBody =>
      'A calm daily cockpit for your goals, health, faith and knowledge.';

  @override
  String get pulseAboutLegalese => 'Private by design. Your data stays yours.';

  @override
  String get pulseClose => 'Close';

  @override
  String get todayHomeGreetingMorning => 'Good morning';

  @override
  String get todayHomeGreetingAfternoon => 'Good afternoon';

  @override
  String get todayHomeGreetingEvening => 'Good evening';

  @override
  String get todayHomeHeroLabel => 'Today\'s Highlight';

  @override
  String get todayHomeHeroEmptyMessage =>
      'Your day is open. Choose one thing worth 60–90 minutes.';

  @override
  String get todayHomeHeroPlanToday => 'Plan today';

  @override
  String get todayHomeEnterLaserMode => 'Enter Laser Mode';

  @override
  String get todayHomeHeroProgressLabel => 'Highlight window';

  @override
  String get todayHomeCategoryUrgency => 'Urgency';

  @override
  String get todayHomeCategoryJoy => 'Joy';

  @override
  String get todayHomeCategorySatisfaction => 'Satisfaction';

  @override
  String get todayHomeCloseDay => 'Close the day';

  @override
  String get todayHomeNextUp => 'Next up';

  @override
  String get todayHomeNothingScheduled =>
      'Nothing scheduled yet — your calendar is clear.';

  @override
  String get todayHomeTriageBannerTitle => 'Pending triage';

  @override
  String get todayHomeTriageOpenAll => 'Review all';

  @override
  String get todayHomePillsTitle => 'Micro-habits & anchors';

  @override
  String todayHomePrayerAnchor(String prayer, String clock) {
    return '$prayer at $clock';
  }

  @override
  String get todayHomeOfflineNote =>
      'Showing your saved day. It syncs when you\'re back online.';

  @override
  String get todayHomeErrorTitle => 'Something went wrong.';

  @override
  String get todayHomeErrorMessage => 'We couldn\'t load your day. Try again.';

  @override
  String get todayHomeRetry => 'Retry';

  @override
  String get todayHomeSettings => 'Settings';

  @override
  String get todayHomeQuickCaptureTitle => 'Quick capture';

  @override
  String get todayHomeQuickCaptureMemory => 'Add memory moment';

  @override
  String get todayHomeQuickCaptureExpense => 'Log expense';

  @override
  String get todayHomeQuickCaptureLaser => 'Start laser session';

  @override
  String get todayHomeQuickCaptureVoice => 'Voice note';

  @override
  String get todayHomeQuickCaptureComingSoon => 'Arrives with its module';

  @override
  String get todayHomePrayerFajr => 'Fajr';

  @override
  String get todayHomePrayerDhuhr => 'Dhuhr';

  @override
  String get todayHomePrayerAsr => 'Asr';

  @override
  String get todayHomePrayerMaghrib => 'Maghrib';

  @override
  String get todayHomePrayerIsha => 'Isha';

  @override
  String get supervisorAlternativeSlots => 'Alternative times';

  @override
  String get supervisorConflictNotice => 'This slot overlaps another event.';

  @override
  String get supervisorNoCalendarNotice =>
      'No writable calendar is connected yet.';

  @override
  String get supervisorConnectCalendar => 'Connect a calendar';

  @override
  String get supervisorShiftedToNextSlot => 'Moved to the next best slot.';

  @override
  String get supervisorChangeReverted =>
      'Change reverted — the proposal is back.';

  @override
  String get supervisorActionInFlight => 'Updating the proposal…';

  @override
  String get warRoomTitle => 'Strategy War Room';

  @override
  String get warRoomGroupReview => 'REVIEW';

  @override
  String get warRoomGroupWork => 'WORK';

  @override
  String get warRoomGroupModules => 'MODULES';

  @override
  String get warRoomGroupSystem => 'SYSTEM';

  @override
  String get warRoomToday => 'Today';

  @override
  String get warRoomWeeklyWarRoom => 'Weekly War Room';

  @override
  String get warRoomMemoryTimeline => 'Memory Timeline';

  @override
  String get warRoomClickupWorkspaces => 'ClickUp Workspaces';

  @override
  String get warRoomFinanceLedger => 'Finance Ledger';

  @override
  String get warRoomHealthHabits => 'Health & Habits';

  @override
  String get warRoomKnowledgeLibrary => 'Knowledge Library';

  @override
  String get warRoomConnectorsSettings => 'Connectors & Settings';

  @override
  String get warRoomGraceMode => 'Grace Mode';

  @override
  String get warRoomMemoryInspector => 'Memory Inspector';

  @override
  String get warRoomExportData => 'Export data';

  @override
  String get warRoomDeleteAccount => 'Delete account';

  @override
  String get warRoomExportDeleteAccount => 'Export / Delete Account';

  @override
  String get warRoomCollapseRail => 'Collapse navigation';

  @override
  String get warRoomExpandRail => 'Expand navigation';

  @override
  String get warRoomCollapseInspector => 'Collapse inspector';

  @override
  String get warRoomExpandInspector => 'Expand inspector';

  @override
  String get warRoomCollapseCanvas => 'Collapse canvas';

  @override
  String get warRoomExpandCanvas => 'Expand canvas';

  @override
  String get warRoomPaletteTrigger => 'Commands ⌘K';

  @override
  String get warRoomPaletteTrigger2 => 'Commands Ctrl+K';

  @override
  String get warRoomPaletteHint => 'Press ⌘K for commands';

  @override
  String get warRoomPaletteHint2 => 'Press Ctrl+K for commands';

  @override
  String get warRoomPaletteTitle => 'Command Palette';

  @override
  String get warRoomPaletteSearchHint => 'Jump to a section or action…';

  @override
  String get warRoomPaletteEmpty => 'No matching results. Try another word.';

  @override
  String get warRoomPaletteSections => 'Sections';

  @override
  String get warRoomPaletteActions => 'Actions';

  @override
  String get warRoomPaletteSettings => 'Settings';

  @override
  String get warRoomPaletteRecent => 'Recent';

  @override
  String get warRoomActionToday => 'Open Today timeline';

  @override
  String get warRoomActionWeekly => 'Open Weekly War Room';

  @override
  String get warRoomActionMemory => 'Open Memory Timeline';

  @override
  String get warRoomActionClickup => 'Open ClickUp Workspaces';

  @override
  String get warRoomActionFinance => 'Open Finance Ledger';

  @override
  String get warRoomActionHealth => 'Open Health & Habits';

  @override
  String get warRoomActionKnowledge => 'Open Knowledge Library';

  @override
  String get warRoomActionSettings => 'Open Connectors & Settings';

  @override
  String get warRoomActionMemoryInspector => 'Open Memory Inspector';

  @override
  String get warRoomActionDayView => 'Switch to Day grid';

  @override
  String get warRoomActionWeekView => 'Switch to Week grid';

  @override
  String get warRoomActionRefresh => 'Refresh War Room data';

  @override
  String get warRoomActionRunReview => 'Run weekly review';

  @override
  String get warRoomActionRefreshBriefing => 'Refresh today’s briefing';

  @override
  String get warRoomActionToggleInspector => 'Toggle inspector';

  @override
  String get warRoomActionToggleRail => 'Toggle navigation rail';

  @override
  String get warRoomActionToggleCanvas => 'Toggle main canvas';

  @override
  String get warRoomActionOpenProposals => 'Review schedule proposals';

  @override
  String get warRoomActionOpenReview => 'Open weekly review';

  @override
  String get warRoomDetailDayGrid => 'Actual vs planned, hour by hour';

  @override
  String get warRoomDetailWeekChart => 'Seven-day telemetry bars in minutes';

  @override
  String get warRoomDetailRefresh => 'Reload the latest dashboard snapshot';

  @override
  String get warRoomDetailRunReview => 'Generate the weekly strategy review';

  @override
  String get warRoomDetailRefreshBriefing => 'Regenerate today’s AI briefing';

  @override
  String get warRoomDetailOpenProposals =>
      'Approve, shift or dismiss proposed slots';

  @override
  String get warRoomDetailOpenReview =>
      'Latest weekly review and insight cards';

  @override
  String get warRoomDetailToggleInspector =>
      'Collapse or expand the right assistant';

  @override
  String get warRoomDetailToggleRail =>
      'Collapse or expand the left navigation';

  @override
  String get warRoomDetailToggleCanvas => 'Collapse or expand the center desk';

  @override
  String get warRoomActualHeading => 'Actual · Mac telemetry';

  @override
  String get warRoomActualHeading2 => 'Actual · Device telemetry';

  @override
  String get warRoomPlannedHeading => 'Planned · Anchors';

  @override
  String get warRoomDayView => 'Day';

  @override
  String get warRoomWeekView => 'Week';

  @override
  String get warRoomLegendActual => 'Actual';

  @override
  String get warRoomLegendPlanned => 'Planned';

  @override
  String get warRoomLegendHighlight => 'Highlight';

  @override
  String get warRoomLegendPrayers => 'Prayers';

  @override
  String get warRoomLegendProposals => 'Proposals';

  @override
  String get warRoomLegendNow => 'Now';

  @override
  String get warRoomPrayersLabel => 'Prayer anchors';

  @override
  String get warRoomDeepWorkLabel => 'Deep Work';

  @override
  String get warRoomWorkMaintenanceLabel => 'Work Maintenance';

  @override
  String get warRoomDriftLabel => 'Drift';

  @override
  String get warRoomOtherLabel => 'Other';

  @override
  String get warRoomCalendarLayerLabel => 'Calendar';

  @override
  String get warRoomLaserActive => 'Laser focus active';

  @override
  String get warRoomLaserIdle => 'Laser focus idle';

  @override
  String get warRoomAllDayLabel => 'All day';

  @override
  String get warRoomProposedMarkerLabel => 'Proposed';

  @override
  String get warRoomApprovedMarkerLabel => 'Added to calendar';

  @override
  String get warRoomDismissedMarkerLabel => 'Dismissed';

  @override
  String get warRoomNothingPlannedForDay =>
      'No Highlight or prayer logged for this day.';

  @override
  String get warRoomNoTelemetryForDay =>
      'No Mac telemetry received for this day.';

  @override
  String get warRoomNoActualBlocksForDay =>
      'No actual blocks recorded for this day.';

  @override
  String get warRoomNoPlannedAnchorsForDay => 'Nothing planned for this day.';

  @override
  String warRoomTotalActualLabel(String arg1) {
    return 'Actual: $arg1';
  }

  @override
  String warRoomTotalFocusedLabel(String arg1) {
    return 'Focused: $arg1';
  }

  @override
  String get warRoomWeekDelta => 'Same as last week';

  @override
  String warRoomWeekDelta2(String arg1) {
    return '+$arg1 vs last week';
  }

  @override
  String warRoomWeekDelta3(String arg1) {
    return '−$arg1 vs last week';
  }

  @override
  String warRoomHighlightWindowSemantics(String arg1, String arg2) {
    return 'Highlight $arg1, $arg2';
  }

  @override
  String warRoomActualBlockSemantics(String arg1, String arg2, String arg3) {
    return 'Actual block $arg1, $arg2, $arg3';
  }

  @override
  String warRoomPrayerAnchorSemantics(String arg1, String arg2, String arg3) {
    return '$arg1, $arg2, $arg3';
  }

  @override
  String warRoomTimelineEntrySemantics(String arg1, String arg2) {
    return '$arg1, $arg2';
  }

  @override
  String warRoomWeekBarTooltip(
    String arg1,
    String arg2,
    String arg3,
    String arg4,
  ) {
    return '$arg1 · Focused $arg2 · Maintenance $arg3 · Drift $arg4';
  }

  @override
  String get warRoomEmptyTitle =>
      'The Strategy War Room begins with your first locked-in Highlight.';

  @override
  String get warRoomEmptyMessage =>
      'Lock today’s Highlight, then follow your actual time beside your planned anchors.';

  @override
  String get warRoomEmptyCta => 'Lock today’s Highlight';

  @override
  String get warRoomMemoryEmptyTitle => 'Your notes will appear here';

  @override
  String get warRoomMemoryEmptyMessage =>
      'Facts you confirm and books you add will appear on this timeline.';

  @override
  String get warRoomClickupEmptyTitle => 'No ClickUp workspace connected yet';

  @override
  String get warRoomClickupEmptyMessage =>
      'Connect a ClickUp workspace to see its tasks here.';

  @override
  String get warRoomClickupConnectCta => 'Connect ClickUp';

  @override
  String get warRoomErrorTitle => 'The Strategy War Room couldn’t load';

  @override
  String get warRoomErrorMessage => 'Try again — your data is safely stored.';

  @override
  String get warRoomRetry => 'Retry';

  @override
  String get warRoomOfflineBanner => 'Offline — showing the last cached data.';

  @override
  String warRoomOfflineBannerWithSync(String arg1) {
    return 'Offline — showing the last cached data. Last synced $arg1.';
  }

  @override
  String get warRoomRefresh => 'Refresh';

  @override
  String warRoomLastSynced(String arg1) {
    return 'Last synced $arg1';
  }

  @override
  String get warRoomSyncing => 'Syncing…';

  @override
  String get warRoomMinWidthTitle =>
      'Widen the window to 1024px or more to open the Strategy War Room.';

  @override
  String get warRoomMinWidthSubcopy =>
      'The Strategy War Room is designed for a desktop screen.';

  @override
  String get warRoomDesktopRequiredTitle =>
      'The Strategy War Room is on desktop';

  @override
  String get warRoomDesktopRequiredMessage =>
      'Open the Strategy War Room from the desktop app for the full desk.';

  @override
  String get warRoomBackToPulse => 'Back to Pulse';

  @override
  String get warRoomInspectorTitle => 'System 2 Context Assistant';

  @override
  String get warRoomInspectorTabAssistant => 'Assistant';

  @override
  String get warRoomInspectorTabReview => 'Review';

  @override
  String get warRoomPriorityTitle => 'Priority breakdown';

  @override
  String get warRoomLinkedNotesTitle => 'Linked books & notes';

  @override
  String get warRoomOpenLibrary => 'Open library';

  @override
  String warRoomMoreNotes(String arg1) {
    return '+$arg1 more';
  }

  @override
  String get warRoomReviewStudioTitle => 'Weekly Strategy Review Studio';

  @override
  String get warRoomBriefingLabel => 'Today’s briefing';

  @override
  String get warRoomNoBriefing => 'Today’s briefing hasn’t been prepared yet.';

  @override
  String get warRoomRefreshBriefing => 'Refresh briefing';

  @override
  String get warRoomBriefingCached => 'Saved briefing';

  @override
  String get warRoomBriefingRefreshFailed =>
      'Couldn’t refresh the briefing. Try again.';

  @override
  String get warRoomNoLinkedNotes => 'No linked notes yet.';

  @override
  String get warRoomNoReview =>
      'Your weekly review hasn’t started yet — begin your first review.';

  @override
  String get warRoomRunningReview => 'Preparing your weekly review…';

  @override
  String get warRoomReviewFailed =>
      'The weekly review couldn’t be prepared right now. Try again shortly.';

  @override
  String get warRoomReviewDeferredTitle => 'Weekly review is queued for later';

  @override
  String get warRoomReviewDeferredMessage =>
      'Your quota is busy right now. We’ll keep your place — retry in a little while.';

  @override
  String warRoomReviewDeferredMessage2(String arg1) {
    return 'Your quota is busy right now. Try again in about $arg1.';
  }

  @override
  String warRoomQuotaUsed(String arg1) {
    return '$arg1% of this window’s quota used';
  }

  @override
  String get warRoomRetryReview => 'Retry review';

  @override
  String warRoomReviewWeek(String arg1) {
    return 'Week of $arg1';
  }

  @override
  String warRoomGeneratedAt(String arg1) {
    return 'Generated $arg1';
  }

  @override
  String get warRoomInspectorEmptyTitle =>
      'The context assistant is waiting for your data';

  @override
  String get warRoomInspectorEmptyMessage =>
      'Your briefing, linked notes and weekly review will appear here.';

  @override
  String get warRoomPrayerName => 'Fajr';

  @override
  String get warRoomPrayerName2 => 'Dhuhr';

  @override
  String get warRoomPrayerName3 => 'Asr';

  @override
  String get warRoomPrayerName4 => 'Maghrib';

  @override
  String get warRoomPrayerName5 => 'Isha';

  @override
  String get warRoomPrayerStatus => 'Logged';

  @override
  String get warRoomPrayerStatus2 => 'In congregation';

  @override
  String get warRoomPrayerStatus3 => 'Late';

  @override
  String get warRoomPrayerStatus4 => 'Not logged';

  @override
  String get warRoomPrayerStatus5 => 'Upcoming';

  @override
  String get warRoomPrayerStatus6 => 'Scheduled';

  @override
  String get warRoomFocusClassLabel => 'Deep work';

  @override
  String get warRoomFocusClassLabel2 => 'Maintenance';

  @override
  String get warRoomFocusClassLabel3 => 'Light admin';

  @override
  String get warRoomFocusClassLabel4 => 'Errands';

  @override
  String get warRoomFocusClassLabel5 => 'Connection';

  @override
  String get warRoomClickupWorkspaceTag => 'Work';

  @override
  String get warRoomClickupWorkspaceTag2 => 'Private project';

  @override
  String get warRoomClickupWorkspaceTag3 => 'Workspace';

  @override
  String get warRoomClickupStatus => 'Open';

  @override
  String get warRoomClickupStatus2 => 'In progress';

  @override
  String get warRoomClickupStatus3 => 'Done';

  @override
  String get warRoomClickupStatus4 => 'Closed';

  @override
  String get warRoomClickupStatus5 => 'In review';

  @override
  String get warRoomClickupGroupPrivate => 'Private';

  @override
  String warRoomClickupDue(String arg1) {
    return 'Due $arg1';
  }

  @override
  String get warRoomClickupComplete => 'Complete';

  @override
  String get warRoomClickupFocus => 'Focus';

  @override
  String get warRoomClickupPriority => 'High priority';

  @override
  String get warRoomClickupPriority2 => 'Medium priority';

  @override
  String get warRoomClickupPriority3 => 'Low priority';

  @override
  String get warRoomLinkedNoteTypeToken => 'Book';

  @override
  String get warRoomLinkedNoteTypeToken2 => 'Course';

  @override
  String get warRoomLinkedNoteTypeToken3 => 'Note';

  @override
  String get warRoomLinkedNoteTypeToken4 => 'Fact';

  @override
  String get warRoomLinkedNoteTypeToken5 => 'Knowledge';

  @override
  String get warRoomLinkedNoteTypeToken6 => 'Memory';

  @override
  String get warRoomLinkedNoteTypeToken7 => 'Finance';

  @override
  String get warRoomLinkedNoteTypeToken8 => 'Health';

  @override
  String get warRoomLinkedNoteTypeToken9 => 'Career';

  @override
  String get warRoomLinkedNoteTypeToken10 => 'Business';

  @override
  String get warRoomLinkedNoteTypeToken11 => 'Spiritual';

  @override
  String get warRoomLinkedNoteTypeToken12 => 'Relationships';

  @override
  String get warRoomReviewCardKind => 'Weekly scorecard';

  @override
  String get warRoomReviewCardKind2 => 'Schedule proposal';

  @override
  String get warRoomReviewCardKind3 => 'Integration approval';

  @override
  String get warRoomReviewCardKind4 => 'Acquisition ROI';

  @override
  String get warRoomReviewCardKind5 => 'Insight card';

  @override
  String get warRoomProposalSourceLabel => 'Finance';

  @override
  String get warRoomProposalSourceLabel2 => 'Health';

  @override
  String get warRoomProposalSourceLabel3 => 'Career';

  @override
  String get warRoomProposalSourceLabel4 => 'Business';

  @override
  String get warRoomProposalSourceLabel5 => 'Knowledge';

  @override
  String get warRoomProposalSourceLabel6 => 'Spiritual';

  @override
  String get warRoomProposalSourceLabel7 => 'Relationships';

  @override
  String get warRoomProposalSourceLabel8 => 'Schedule';

  @override
  String get financeCopy1 => 'Finance';

  @override
  String get financeCopy2 => 'Try again';

  @override
  String get financeCopy3 => 'Cancel';

  @override
  String get financeCopy4 => 'Save';

  @override
  String get financeCopy5 => 'Saving…';

  @override
  String get financeCopy6 => 'Close';

  @override
  String get financeCopy7 => 'Undo';

  @override
  String get financeCopy8 => 'Edit';

  @override
  String get financeCopy9 => 'Delete';

  @override
  String get financeCopy10 => 'Loading your money…';

  @override
  String get financeCopy11 => 'Showing cached data — will sync when online';

  @override
  String get financeCopy12 => 'Needs category';

  @override
  String get financeCopy13 => 'Not set';

  @override
  String get financeCopy14 => 'Amount';

  @override
  String get financeCopy15 => 'Wallet';

  @override
  String get financeCopy16 => 'Essential Needs';

  @override
  String get financeCopy17 => 'Business Investment';

  @override
  String get financeCopy18 => 'Self-Growth';

  @override
  String get financeCopy19 => 'Charity & Family';

  @override
  String get financeCopy20 => 'Lifestyle & Wants';

  @override
  String get financeCopy21 => 'Internal Transfer';

  @override
  String get financeCopy22 => 'Receivable';

  @override
  String get financeCopy23 => 'Add your first wallet';

  @override
  String get financeCopy24 =>
      'Add your first wallet to see your money at a glance.';

  @override
  String get financeCopy25 => 'Add wallet';

  @override
  String get financeCopy26 => 'Couldn\'t load your finance view';

  @override
  String get financeCopy27 => 'Check your connection and try again.';

  @override
  String get financeCopy28 => 'Wallets';

  @override
  String get financeCopy29 => 'Total balance';

  @override
  String get financeCopy30 => 'Each currency is shown separately.';

  @override
  String get financeCopy31 => 'Log expense';

  @override
  String get financeCopy32 => 'Add income';

  @override
  String get financeCopy33 => 'Transfer';

  @override
  String get financeCopy34 => 'Refresh';

  @override
  String get financeCopy35 => 'Review transactions';

  @override
  String get financeCopy36 => 'More options';

  @override
  String get financeCopy37 => 'iOS Shortcuts setup';

  @override
  String get financeCopy38 => 'Review';

  @override
  String get financeCopy39 => 'Spending categories';

  @override
  String financeCopy40(String parts) {
    return 'Spending by category: $parts';
  }

  @override
  String get financeCopy41 => 'No spending in this period yet.';

  @override
  String get financeCopy42 => 'This month & runway';

  @override
  String get financeCopy43 => 'Income';

  @override
  String get financeCopy44 => 'Spending';

  @override
  String get financeCopy45 => 'Net';

  @override
  String get financeCopy46 => 'This month';

  @override
  String get financeCopy47 => 'Runway';

  @override
  String get financeCopy48 =>
      'How long your liquid balances cover essential spending at the current monthly pace.';

  @override
  String get financeCopy49 =>
      'Add a few essential expenses to estimate your runway.';

  @override
  String get financeCopy50 => 'Recurring bills';

  @override
  String get financeCopy51 => 'No bills due in the next 3 days';

  @override
  String get financeCopy52 => 'Overdue';

  @override
  String get financeCopy53 => 'Mark paid';

  @override
  String get financeCopy54 => 'Snooze 1 day';

  @override
  String get financeCopy55 => 'Add bill';

  @override
  String get financeCopy56 => 'Weekly';

  @override
  String get financeCopy57 => 'Monthly';

  @override
  String get financeCopy58 => 'Custom';

  @override
  String get financeCopy59 => 'Title';

  @override
  String get financeCopy60 => 'Next due date';

  @override
  String get financeCopy61 => 'Remind before (hours)';

  @override
  String get financeCopy62 => 'Type';

  @override
  String get financeCopy63 => 'Bill';

  @override
  String get financeCopy64 => 'Repeat';

  @override
  String get financeCopy65 => 'Income';

  @override
  String get financeCopy66 => 'Wallet (optional)';

  @override
  String get financeCopy67 => 'Save bill';

  @override
  String get financeCopy68 => 'Couldn\'t save that bill. Try again.';

  @override
  String get financeCopy69 => 'Delete this bill?';

  @override
  String get financeCopy70 =>
      'Upcoming reminders stop and past entries stay in your ledger.';

  @override
  String get financeCopy71 => 'Bill marked paid';

  @override
  String get financeCopy72 => 'Enter a title';

  @override
  String get financeCopy73 => 'Enter hours between 1 and 168';

  @override
  String get financeCopy74 => 'Bill saved';

  @override
  String get financeCopy75 => 'Bill deleted';

  @override
  String get financeCopy76 => 'Snoozed by one day';

  @override
  String get financeCopy77 => 'Couldn\'t update that bill. Try again.';

  @override
  String get financeCopy78 => 'Search merchant, party or note…';

  @override
  String get financeCopy79 => 'Clear search';

  @override
  String get financeCopy80 => 'No matching transactions';

  @override
  String get financeCopy81 => 'Try another name or clear the search.';

  @override
  String get financeCopy82 => 'Searching saved transactions on this device';

  @override
  String get financeCopy83 => 'All';

  @override
  String get financeCopy84 => 'Last 30 days';

  @override
  String get financeCopy85 => 'Any date';

  @override
  String get financeCopy86 => 'Clear filters';

  @override
  String get financeCopy87 => 'Load more';

  @override
  String get financeCopy88 => 'Loading more…';

  @override
  String get financeCopy89 => 'Transactions';

  @override
  String get financeCopy90 => 'No transactions yet';

  @override
  String get financeCopy91 =>
      'Add an expense or connect SMS alerts to see it here.';

  @override
  String get financeCopy92 => 'Today';

  @override
  String get financeCopy93 => 'Yesterday';

  @override
  String get financeCopy94 => 'Ledger';

  @override
  String get financeCopy95 => 'Insights';

  @override
  String get financeCopy96 => 'Bills';

  @override
  String get financeCopy97 => 'All wallets';

  @override
  String get financeCopy98 => 'Transaction details';

  @override
  String get financeCopy99 => 'Edit transaction';

  @override
  String get financeCopy100 => 'Delete this transaction?';

  @override
  String get financeCopy101 =>
      'The wallet balance will be adjusted. This cannot be undone.';

  @override
  String get financeCopy102 => 'Transaction updated';

  @override
  String get financeCopy103 => 'Transaction deleted';

  @override
  String get financeCopy104 => 'Couldn\'t delete that transaction. Try again.';

  @override
  String get financeCopy105 => 'Couldn\'t update that transaction. Try again.';

  @override
  String get financeCopy106 => 'Source';

  @override
  String get financeCopy107 => 'SMS';

  @override
  String get financeCopy108 => 'Manual';

  @override
  String get financeCopy109 => 'Quick add';

  @override
  String get financeCopy110 => 'Not specified';

  @override
  String get financeCopy111 => 'Original message';

  @override
  String get financeCopy112 => 'Show original message';

  @override
  String get financeCopy113 => 'Hide original message';

  @override
  String financeCopy114(String percent) {
    return 'Parser confidence $percent%';
  }

  @override
  String get financeCopy115 => 'Date';

  @override
  String get financeCopy116 => 'Merchant';

  @override
  String get financeCopy117 => 'Counterparty';

  @override
  String get financeCopy118 => 'Choose date';

  @override
  String get financeCopy119 => 'Quick expense';

  @override
  String get financeCopy120 => 'e.g. 50 taxi cash';

  @override
  String get financeCopy121 => 'Add expense';

  @override
  String get financeCopy122 => 'Save transaction';

  @override
  String get financeCopy123 => 'Couldn\'t save that expense. Try again.';

  @override
  String get financeCopy124 => 'Or describe it in words';

  @override
  String get financeCopy125 => 'Expense';

  @override
  String get financeCopy126 => 'Enter an amount';

  @override
  String get financeCopy127 => 'Enter a valid amount like 120.50';

  @override
  String get financeCopy128 => 'Amount must be zero or more';

  @override
  String get financeCopy129 => 'Amount must be greater than zero';

  @override
  String get financeCopy130 => 'Choose a wallet';

  @override
  String get financeCopy131 => 'Choose two different wallets';

  @override
  String get financeCopy132 => 'Choose two wallets with the same currency';

  @override
  String get financeCopy133 => 'Add a wallet first to record transactions.';

  @override
  String get financeCopy134 => 'Who was it with?';

  @override
  String get financeCopy135 => 'Optional note';

  @override
  String get financeCopy136 => 'Note (optional)';

  @override
  String get financeCopy137 => 'From wallet';

  @override
  String get financeCopy138 => 'To wallet';

  @override
  String get financeCopy139 => 'This wallet uses a different currency.';

  @override
  String get financeCopy140 => 'We couldn\'t match a wallet for this capture.';

  @override
  String get financeCopy141 => 'Check the fields and try again.';

  @override
  String get financeCopy142 => 'We couldn\'t find that item anymore.';

  @override
  String get financeCopy143 => 'Couldn\'t save. Try again.';

  @override
  String get financeCopy144 =>
      'That request was already sent. Refresh and try again.';

  @override
  String get financeCopy145 =>
      'Couldn\'t parse that message. Check the text and try again.';

  @override
  String get financeCopy146 => 'Expense added';

  @override
  String get financeCopy147 => 'Income added';

  @override
  String get financeCopy148 => 'Transfer recorded';

  @override
  String get financeCopy149 => 'Couldn\'t undo. Try again.';

  @override
  String get financeCopy150 => 'New wallet';

  @override
  String get financeCopy151 => 'Edit wallet';

  @override
  String get financeCopy152 => 'Adjust balance';

  @override
  String get financeCopy153 => 'Wallet name';

  @override
  String get financeCopy154 => 'Enter a wallet name';

  @override
  String get financeCopy155 => 'Keep the name under 80 characters';

  @override
  String get financeCopy156 => 'Wallet type';

  @override
  String get financeCopy157 => 'Currency';

  @override
  String get financeCopy158 => 'Opening balance (optional)';

  @override
  String get financeCopy159 => 'Enter a valid amount like 2500 or 2500.50';

  @override
  String get financeCopy160 => 'Opening balance cannot be negative';

  @override
  String get financeCopy161 => 'Actual balance';

  @override
  String get financeCopy162 => 'Enter the balance you actually have';

  @override
  String get financeCopy163 => 'Adjustment note (optional)';

  @override
  String get financeCopy164 =>
      'We add a balancing entry so your ledger matches reality.';

  @override
  String get financeCopy165 => 'Save balance';

  @override
  String get financeCopy166 => 'Balance updated';

  @override
  String get financeCopy167 => 'Delete wallet';

  @override
  String get financeCopy168 => 'Delete this wallet?';

  @override
  String get financeCopy169 =>
      'Transactions stay in history but the wallet disappears from your list.';

  @override
  String get financeCopy170 =>
      'This wallet has transactions, so it cannot be deleted.';

  @override
  String get financeCopy171 =>
      'Currency can no longer change after transactions exist.';

  @override
  String get financeCopy172 => 'Cash';

  @override
  String get financeCopy173 => 'Bank account';

  @override
  String get financeCopy174 => 'Mobile wallet';

  @override
  String get financeCopy175 => 'Credit card';

  @override
  String get financeCopy176 => 'Investments';

  @override
  String get financeCopy177 => 'Business';

  @override
  String get financeCopy178 => 'Couldn\'t add that wallet. Try again.';

  @override
  String get financeCopy179 => 'Couldn\'t save the wallet. Try again.';

  @override
  String get financeCopy180 => 'Wallet deleted';

  @override
  String financeCopy181(String current, String total) {
    return '$current of $total';
  }

  @override
  String get financeCopy182 => 'No transactions waiting for review';

  @override
  String get financeCopy183 =>
      'When a capture needs your category, it appears here.';

  @override
  String get financeCopy184 => 'Open Finance';

  @override
  String get financeCopy185 => 'Couldn\'t load this transaction';

  @override
  String get financeCopy186 =>
      'Showing saved transactions — confirmations will send when online';

  @override
  String get financeCopy187 => 'Laya suggests';

  @override
  String get financeCopy188 => 'Spending category';

  @override
  String get financeCopy189 => 'Merchant / Counterparty';

  @override
  String get financeCopy190 => 'Confirm';

  @override
  String get financeCopy191 => 'Skip';

  @override
  String get financeCopy192 => 'Choose a category to confirm';

  @override
  String get financeCopy193 =>
      'Impulse purchase? Take a moment before confirming';

  @override
  String get financeCopy194 => 'Confirmed';

  @override
  String get financeCopy195 => 'Saved on your device — will send when online';

  @override
  String get financeCopy196 => 'Couldn\'t save that category. Try again.';

  @override
  String get financeCopy197 => 'All caught up';

  @override
  String get financeCopy198 => 'By category';

  @override
  String get financeCopy199 => 'Back to Finance';

  @override
  String get financeCopy200 =>
      '1–5 choose category · Enter confirm · S skip · U undo';

  @override
  String get financeCopy201 => 'Unknown merchant';

  @override
  String get financeCopy202 => 'Set up iOS Shortcuts';

  @override
  String get financeCopy203 =>
      'Connect your Egyptian bank, InstaPay and Vodafone Cash alerts in a few taps.';

  @override
  String get financeCopy204 => 'Apple Pay Tap-to-Pay';

  @override
  String get financeCopy205 => 'Banque Misr';

  @override
  String get financeCopy206 => 'CIB';

  @override
  String get financeCopy207 => 'NBE';

  @override
  String get financeCopy208 => 'QNB Alahli';

  @override
  String get financeCopy209 => 'InstaPay';

  @override
  String get financeCopy210 => 'Vodafone Cash';

  @override
  String get financeCopy211 => 'Personal Automation for NFC payments';

  @override
  String get financeCopy212 => 'Bank SMS alerts';

  @override
  String get financeCopy213 => 'Card and account SMS alerts';

  @override
  String get financeCopy214 => 'Transfer notifications';

  @override
  String get financeCopy215 => 'Wallet SMS notifications';

  @override
  String get financeCopy216 => 'Back to sources';

  @override
  String get financeCopy217 => 'Back to automation';

  @override
  String get financeCopy218 => 'Automation';

  @override
  String get financeCopy219 => 'Preview';

  @override
  String financeCopy220(String step, String total, String label) {
    return 'Step $step of $total: $label';
  }

  @override
  String get financeCopy221 => 'Choose a source';

  @override
  String get financeCopy222 => 'Loading template details…';

  @override
  String get financeCopy223 => 'Couldn\'t refresh template details';

  @override
  String get financeCopy224 =>
      'Showing the bundled setup details. Check your connection and try again.';

  @override
  String get financeCopy225 => 'Personal Automation steps';

  @override
  String get financeCopy226 =>
      'Open the Shortcuts app → Automation tab → New Automation → NFC.';

  @override
  String get financeCopy227 =>
      'Choose Run Immediately and turn off Ask Before Running.';

  @override
  String get financeCopy228 =>
      'Add the “Capture Wallet Transaction” action (records the wallet transaction).';

  @override
  String get financeCopy229 =>
      'Return here and tap Analyze message to preview the result.';

  @override
  String get financeCopy230 =>
      'Open the Shortcuts app → Automation tab → New Automation → “Message received”.';

  @override
  String get financeCopy231 =>
      'Set the sender filter to this source’s sender ID (shown in the source card above).';

  @override
  String get financeCopy232 =>
      'Add the “Capture Bank SMS” action (records the bank message), then wire its Message Text field to the incoming message content.';

  @override
  String get financeCopy233 => 'Sender IDs';

  @override
  String get financeCopy234 =>
      'Use these in the message automation’s sender filter.';

  @override
  String get financeCopy235 => 'Message keywords';

  @override
  String get financeCopy236 =>
      'Apple Pay needs no template. Create the NFC automation, then add the Capture Wallet Transaction action.';

  @override
  String get financeCopy237 => 'Shortcut template';

  @override
  String get financeCopy238 =>
      'The template is a JSON configuration with this source’s sender IDs and trigger keywords. Share it to Files so it stays with your notes while you build the automation.';

  @override
  String get financeCopy239 => 'Share template';

  @override
  String get financeCopy240 => 'Opening share sheet…';

  @override
  String financeCopy241(String name) {
    return 'Opened share options for ⁨$name⁩';
  }

  @override
  String get financeCopy242 =>
      'Couldn\'t open the share sheet on this device. Try again after updating the app.';

  @override
  String get financeCopy243 => 'Try sharing again';

  @override
  String get financeCopy244 => 'Continue to preview';

  @override
  String get financeCopy245 => 'Before you start';

  @override
  String get financeCopy246 => 'An iPhone with the Shortcuts app';

  @override
  String get financeCopy247 => 'Bank or wallet SMS alerts enabled';

  @override
  String get financeCopy248 =>
      'A few minutes to create one automation per source';

  @override
  String get financeCopy249 => 'Automatic capture is available on iPhone';

  @override
  String get financeCopy250 =>
      'Bank and wallet SMS capture uses iOS Shortcuts, which only runs on iPhone. On this device, you can add expenses manually from Finance.';

  @override
  String get financeCopy251 => 'What works on this device';

  @override
  String get financeCopy252 =>
      'Log expenses and transfers manually from Finance. They sync to all your devices.';

  @override
  String get financeCopy253 => 'Automatic capture';

  @override
  String get financeCopy254 => 'Set up automatic capture with iOS Shortcuts';

  @override
  String get financeCopy255 =>
      'Available on iPhone — tap to learn what works here';

  @override
  String get financeCopy256 => 'Preview SMS parser';

  @override
  String get financeCopy257 =>
      'Paste an Arabic or English bank, InstaPay or Vodafone Cash SMS.';

  @override
  String get financeCopy258 =>
      'Preview only — nothing is added to your transactions.';

  @override
  String get financeCopy259 => 'Bank or wallet SMS';

  @override
  String get financeCopy260 =>
      'e.g. Debited EGP 450.00 from your card at Zayed Coffee';

  @override
  String get financeCopy261 => 'Analyze message';

  @override
  String get financeCopy262 => 'Analyzing message…';

  @override
  String get financeCopy263 => 'Add a message first';

  @override
  String get financeCopy264 =>
      'Paste a bank or wallet SMS, then tap Analyze message.';

  @override
  String get financeCopy265 => 'Counterparty';

  @override
  String get financeCopy266 => 'Institution';

  @override
  String get financeCopy267 => 'Wallet guess';

  @override
  String get financeCopy268 => 'Not matched to a wallet';

  @override
  String get financeCopy269 => 'Predicted category';

  @override
  String get financeCopy270 => 'Needs a category';

  @override
  String get financeCopy271 => 'Couldn’t parse this message';

  @override
  String get financeCopy272 =>
      'Make sure the message includes an amount, a currency and a word like “debit” or “transfer”, then try again.';

  @override
  String get financeCopy273 => 'Couldn’t analyze this message right now';

  @override
  String get financeCopy274 =>
      'No internet connection — try again when you\'re back online.';

  @override
  String get futureSelfCopy1 => 'Future Self';

  @override
  String get futureSelfCopy2 => 'Ask Coach';

  @override
  String get futureSelfCopy3 => 'North Star';

  @override
  String get futureSelfCopy4 => 'Vision';

  @override
  String get futureSelfCopy5 => 'Anti-Vision';

  @override
  String get futureSelfCopy6 =>
      'No vision written yet — one sentence is enough.';

  @override
  String get futureSelfCopy7 =>
      'You haven\'t named what you refuse to become yet.';

  @override
  String get futureSelfCopy8 => 'Identity';

  @override
  String get futureSelfCopy9 => 'No identity statements yet.';

  @override
  String get futureSelfCopy10 => 'Active season';

  @override
  String get futureSelfCopy11 => 'Edit';

  @override
  String get futureSelfCopy12 => 'Goal Tree';

  @override
  String get futureSelfCopy13 =>
      'No goals yet — add the Boss Fight you are working on this season.';

  @override
  String get futureSelfCopy14 => 'Add your first goal';

  @override
  String get futureSelfCopy15 => 'Coach';

  @override
  String get futureSelfCopy16 =>
      'Ask your coach about your week, or start with a suggestion.';

  @override
  String get futureSelfCopy17 => 'Message your coach';

  @override
  String get futureSelfCopy18 => 'Send';

  @override
  String get futureSelfCopy19 => 'Stop';

  @override
  String get futureSelfCopy20 => 'Regenerate';

  @override
  String get futureSelfCopy21 => 'Load earlier messages';

  @override
  String get futureSelfCopy22 => 'Conversations';

  @override
  String get futureSelfCopy23 => 'Conversation history';

  @override
  String get futureSelfCopy24 => 'New conversation';

  @override
  String get futureSelfCopy25 => 'Untitled conversation';

  @override
  String get futureSelfCopy26 => 'No saved conversations yet.';

  @override
  String get futureSelfCopy27 => 'Delete conversation';

  @override
  String get futureSelfCopy28 => 'Close';

  @override
  String get futureSelfCopy29 => 'Coach is replying…';

  @override
  String get futureSelfCopy30 => 'Coach is thinking…';

  @override
  String get futureSelfCopy31 => 'Reply stopped. You can regenerate it.';

  @override
  String futureSelfCopy32(String season) {
    return 'Context · Active season: $season';
  }

  @override
  String get futureSelfCopy33 => 'Conversation saved';

  @override
  String get futureSelfCopy34 => 'Loading your Future Self…';

  @override
  String get futureSelfCopy35 => 'Your Future Self starts with one sentence.';

  @override
  String get futureSelfCopy36 =>
      'Write your vision and what you refuse to become — your goals gather here.';

  @override
  String get futureSelfCopy37 => 'Write your North Star';

  @override
  String get futureSelfCopy38 => 'Refresh';

  @override
  String get futureSelfCopy39 => 'Showing saved data — reconnecting…';

  @override
  String get futureSelfCopy40 => 'Couldn\'t load your Future Self';

  @override
  String get futureSelfCopy41 =>
      'Couldn\'t load your data. Check your connection and try again.';

  @override
  String get futureSelfCopy42 =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get futureSelfCopy43 =>
      'The service is briefly unavailable. Try again in a moment.';

  @override
  String get futureSelfCopy44 => 'Couldn\'t send';

  @override
  String get futureSelfCopy45 => 'You\'re offline. Reconnect and send again.';

  @override
  String get futureSelfCopy46 =>
      'The coach service is taking a breather. Try again shortly.';

  @override
  String get futureSelfCopy47 =>
      'That message couldn\'t be sent. Check it and try again.';

  @override
  String get futureSelfCopy48 =>
      'This conversation is no longer available. Start a new one.';

  @override
  String get futureSelfCopy49 => 'We couldn\'t send your message. Try again.';

  @override
  String get futureSelfCopy50 => 'You\'ve reached today\'s coach limit.';

  @override
  String futureSelfCopy51(String time) {
    return 'Try again at $time.';
  }

  @override
  String get futureSelfCopy52 => 'Retry';

  @override
  String get futureSelfCopy53 => 'Acquisition ROI';

  @override
  String get futureSelfCopy54 => 'Explore in Knowledge';

  @override
  String get futureSelfCopy55 => 'Free';

  @override
  String get futureSelfCopy56 => 'Best value';

  @override
  String get futureSelfCopy57 => 'Budget check';

  @override
  String get futureSelfCopy58 => 'Weekly Life Review';

  @override
  String futureSelfCopy59(String dateLabel) {
    return 'Week of $dateLabel';
  }

  @override
  String get futureSelfCopy60 => 'Ask about this review';

  @override
  String get futureSelfCopy61 => 'Supervisor Proposal';

  @override
  String get futureSelfCopy62 => 'Changes only apply after your approval.';

  @override
  String get futureSelfCopy63 => 'Approved';

  @override
  String get futureSelfCopy64 => 'Dismissed';

  @override
  String get futureSelfCopy65 => 'Shifted';

  @override
  String get futureSelfCopy66 => 'Expired';

  @override
  String get futureSelfCopy67 => 'Awaiting your approval';

  @override
  String get futureSelfCopy68 => 'MCP tool approval';

  @override
  String get futureSelfCopy69 => 'Read-only';

  @override
  String get futureSelfCopy70 => 'Server';

  @override
  String get futureSelfCopy71 => 'Tool';

  @override
  String get futureSelfCopy72 => 'Arguments';

  @override
  String get futureSelfCopy73 =>
      'Approval-gated write — nothing runs until you approve.';

  @override
  String get futureSelfCopy74 => 'Read-only tool — no changes are made.';

  @override
  String get futureSelfCopy75 => 'Approved.';

  @override
  String get futureSelfCopy76 => 'Denied. Nothing ran.';

  @override
  String get futureSelfCopy77 => 'This approval expired. Ask your coach again.';

  @override
  String get futureSelfCopy78 => 'Confirm';

  @override
  String get futureSelfCopy79 => 'Deny';

  @override
  String get futureSelfCopy80 => 'That action didn’t go through. Try again.';

  @override
  String get futureSelfCopy81 => 'Run weekly review';

  @override
  String get futureSelfCopy82 => 'Preparing your weekly review…';

  @override
  String get futureSelfCopy83 => 'Your weekly review is ready.';

  @override
  String get futureSelfCopy84 => 'Your weekly review is queued.';

  @override
  String futureSelfCopy85(String percent) {
    return 'Coach quota is full right now ($percent% used).';
  }

  @override
  String get futureSelfCopy86 =>
      'Weekly review couldn\'t run right now. Try again.';

  @override
  String futureSelfCopy87(String remaining, String limit) {
    return 'Coach quota · $remaining of $limit left today';
  }

  @override
  String futureSelfCopy88(String percent) {
    return 'Coach quota · $percent% used today';
  }

  @override
  String futureSelfCopy89(String time) {
    return 'Resets at $time';
  }

  @override
  String get futureSelfCopy90 => 'Edit North Star';

  @override
  String get futureSelfCopy91 => 'Edit Goal Tree';

  @override
  String get futureSelfCopy92 => 'What do you refuse to become?';

  @override
  String futureSelfCopy93(String pillarLabel) {
    return 'Vision · $pillarLabel';
  }

  @override
  String get futureSelfCopy94 => 'One per line — \"I am …\"';

  @override
  String get futureSelfCopy95 => 'e.g. Business Launch Season';

  @override
  String get futureSelfCopy96 => 'Save';

  @override
  String get futureSelfCopy97 => 'Saving…';

  @override
  String get futureSelfCopy98 => 'Cancel';

  @override
  String get futureSelfCopy99 =>
      'Add at least one vision, anti-vision or identity line.';

  @override
  String get futureSelfCopy100 => 'Add between 1 and 3 Boss Fights.';

  @override
  String get futureSelfCopy101 => 'Give every goal a title.';

  @override
  String get futureSelfCopy102 => 'Boss Fight';

  @override
  String get futureSelfCopy103 => 'Daily Lever';

  @override
  String get futureSelfCopy104 => 'Add Boss Fight';

  @override
  String get futureSelfCopy105 => 'Add Daily Lever';

  @override
  String get futureSelfCopy106 => 'Remove';

  @override
  String get futureSelfCopy107 => 'Goal title';

  @override
  String get futureSelfCopy108 => 'Supports';

  @override
  String get futureSelfCopy109 => 'You\'re offline. Reconnect and save again.';

  @override
  String get futureSelfCopy110 =>
      'Saving is briefly unavailable. Try again in a moment.';

  @override
  String get futureSelfCopy111 =>
      'Some fields weren\'t accepted. Check them and try again.';

  @override
  String get futureSelfCopy112 => 'Your changes didn\'t save. Try again.';

  @override
  String get futureSelfCopy113 => 'Unsupported card';

  @override
  String get futureSelfCopy114 => 'Deen';

  @override
  String get futureSelfCopy115 => 'Business';

  @override
  String get futureSelfCopy116 => 'Career';

  @override
  String get futureSelfCopy117 => 'Health';

  @override
  String get futureSelfCopy118 => 'Finance';

  @override
  String get futureSelfCopy119 => 'Family';

  @override
  String get futureSelfCopy120 => 'Knowledge';

  @override
  String get futureSelfCopy121 => 'Other';

  @override
  String get knowledgeCopy1 => 'Knowledge Library';

  @override
  String get knowledgeCopy2 => 'Owned';

  @override
  String get knowledgeCopy3 => 'Subscriptions';

  @override
  String get knowledgeCopy4 => 'Before you buy';

  @override
  String get knowledgeCopy5 => 'Refresh';

  @override
  String get knowledgeCopy6 => 'Search & compare';

  @override
  String get knowledgeCopy7 => 'Loading your library…';

  @override
  String get knowledgeCopy8 =>
      'You\'re offline — showing your cached library. It refreshes when you reconnect.';

  @override
  String get knowledgeCopy9 => 'We couldn\'t load your library.';

  @override
  String get knowledgeCopy10 => 'Check your connection and try again.';

  @override
  String get knowledgeCopy11 => 'Try again';

  @override
  String get knowledgeCopy12 => 'Cancel';

  @override
  String get knowledgeCopy13 => 'Close';

  @override
  String get knowledgeCopy14 => 'Undo';

  @override
  String get knowledgeCopy15 => 'Add a book or course';

  @override
  String get knowledgeCopy16 => 'Start your library';

  @override
  String get knowledgeCopy17 =>
      'Add the books, courses, and skills you already own — we\'ll rank them against your current season.';

  @override
  String get knowledgeCopy18 => 'Book';

  @override
  String get knowledgeCopy19 => 'Course';

  @override
  String get knowledgeCopy20 => 'Playlist';

  @override
  String get knowledgeCopy21 => 'Article';

  @override
  String get knowledgeCopy22 => 'Skill';

  @override
  String knowledgeCopy23(String pct) {
    return 'Progress $pct%';
  }

  @override
  String knowledgeCopy24(String pct) {
    return 'Goal relevance $pct%';
  }

  @override
  String get knowledgeCopy25 => 'Not scored yet';

  @override
  String get knowledgeCopy26 => 'Convert to action';

  @override
  String get knowledgeCopy27 => 'Saved as a 7-day experiment';

  @override
  String get knowledgeCopy28 => 'Saved as a micro-habit';

  @override
  String get knowledgeCopy29 => 'Saved as a ClickUp task';

  @override
  String get knowledgeCopy30 => 'Converted';

  @override
  String get knowledgeCopy31 => 'Search your library';

  @override
  String get knowledgeCopy32 => 'Clear search';

  @override
  String get knowledgeCopy33 => 'All';

  @override
  String get knowledgeCopy34 => 'Filter by type';

  @override
  String get knowledgeCopy35 => 'Sort';

  @override
  String get knowledgeCopy36 => 'Goal relevance';

  @override
  String get knowledgeCopy37 => 'Progress';

  @override
  String get knowledgeCopy38 => 'Recently updated';

  @override
  String get knowledgeCopy39 => 'Title (A–Z)';

  @override
  String get knowledgeCopy40 => 'No matches in your library';

  @override
  String get knowledgeCopy41 => 'Try a different search or clear the filters.';

  @override
  String get knowledgeCopy42 => 'Clear filters';

  @override
  String get knowledgeCopy43 => 'Open details';

  @override
  String get knowledgeCopy44 => 'Details';

  @override
  String get knowledgeCopy45 => 'Edit';

  @override
  String get knowledgeCopy46 => 'Delete';

  @override
  String get knowledgeCopy47 => 'More actions';

  @override
  String get knowledgeCopy48 => 'Decrease progress';

  @override
  String get knowledgeCopy49 => 'Increase progress';

  @override
  String get knowledgeCopy50 => 'We couldn\'t update your progress. Try again.';

  @override
  String knowledgeCopy51(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get knowledgeCopy52 =>
      'It will be removed from your library. You can undo right after.';

  @override
  String get knowledgeCopy53 => 'Removed from your library.';

  @override
  String get knowledgeCopy54 => 'We couldn\'t delete that. Try again.';

  @override
  String get knowledgeCopy55 => 'We couldn\'t restore that. Try again.';

  @override
  String get knowledgeCopy56 => 'Edit item';

  @override
  String get knowledgeCopy57 => 'Save changes';

  @override
  String get knowledgeCopy58 => 'Saved.';

  @override
  String get knowledgeCopy59 => 'We couldn\'t save that. Try again.';

  @override
  String get knowledgeCopy60 => 'Notes';

  @override
  String get knowledgeCopy61 =>
      'No notes yet. Add the first insight you want to remember.';

  @override
  String get knowledgeCopy62 => 'Add a note…';

  @override
  String get knowledgeCopy63 => 'Save note';

  @override
  String get knowledgeCopy64 => 'Note added.';

  @override
  String get knowledgeCopy65 => 'We couldn\'t add that note. Try again.';

  @override
  String get knowledgeCopy66 => 'We couldn\'t load the notes.';

  @override
  String get knowledgeCopy67 => 'Experiments';

  @override
  String knowledgeCopy68(String itemTitle) {
    return 'Choose how to turn “$itemTitle” into a concrete step.';
  }

  @override
  String get knowledgeCopy69 => '7-day experiment';

  @override
  String get knowledgeCopy70 => 'Micro-habit';

  @override
  String get knowledgeCopy71 => 'ClickUp task';

  @override
  String get knowledgeCopy72 => 'Tracked as a 7-day experiment.';

  @override
  String get knowledgeCopy73 => 'A small daily habit in Health & Habits.';

  @override
  String get knowledgeCopy74 => 'A task in your private ClickUp list.';

  @override
  String get knowledgeCopy75 => 'Action title';

  @override
  String get knowledgeCopy76 => 'What will you do?';

  @override
  String get knowledgeCopy77 => 'Add a short action title.';

  @override
  String get knowledgeCopy78 => 'Extra details (optional)';

  @override
  String get knowledgeCopy79 => 'Convert';

  @override
  String get knowledgeCopy80 =>
      'We couldn\'t convert that. Check your connection and try again.';

  @override
  String get knowledgeCopy81 => 'Add to your library';

  @override
  String get knowledgeCopy82 => 'ISBN';

  @override
  String get knowledgeCopy83 => 'URL';

  @override
  String get knowledgeCopy84 => 'Manual';

  @override
  String get knowledgeCopy85 => 'ISBN (type or scan)';

  @override
  String get knowledgeCopy86 => 'Scan barcode';

  @override
  String get knowledgeCopy87 => 'Couldn\'t read that barcode. Try again.';

  @override
  String get knowledgeCopy88 => 'Link (https://…)';

  @override
  String get knowledgeCopy89 => 'Title';

  @override
  String get knowledgeCopy90 => 'Title';

  @override
  String get knowledgeCopy91 => 'Author (optional)';

  @override
  String get knowledgeCopy92 => 'Author';

  @override
  String get knowledgeCopy93 => 'Link';

  @override
  String get knowledgeCopy94 => 'Topics (optional)';

  @override
  String get knowledgeCopy95 => 'Type';

  @override
  String get knowledgeCopy96 => 'Topics, comma separated (optional)';

  @override
  String get knowledgeCopy97 => 'Add to library';

  @override
  String get knowledgeCopy98 =>
      'We couldn\'t add that. Check your connection and try again.';

  @override
  String get knowledgeCopy99 => 'Add a title so you can find it later.';

  @override
  String get knowledgeCopy100 =>
      'No included courses yet — we\'re still looking.';

  @override
  String get knowledgeCopy101 => 'Indexing included courses…';

  @override
  String get knowledgeCopy102 => 'We couldn\'t load the included courses.';

  @override
  String get knowledgeCopy103 =>
      'No included courses found for this subscription.';

  @override
  String get knowledgeCopy104 => 'Included courses';

  @override
  String knowledgeCopy105(String countText) {
    return 'Included courses ($countText)';
  }

  @override
  String knowledgeCopy106(String minutesText) {
    return '$minutesText min used in 30 days';
  }

  @override
  String knowledgeCopy107(String pct) {
    return '30-day usage $pct%';
  }

  @override
  String knowledgeCopy108(String valueText) {
    return 'Renews $valueText';
  }

  @override
  String get knowledgeCopy109 => 'Renewal date unknown';

  @override
  String get knowledgeCopy110 => 'weekly';

  @override
  String get knowledgeCopy111 => 'monthly';

  @override
  String get knowledgeCopy112 => 'quarterly';

  @override
  String get knowledgeCopy113 => 'yearly';

  @override
  String get knowledgeCopy114 => 'weekly';

  @override
  String get knowledgeCopy115 => 'monthly';

  @override
  String get knowledgeCopy116 => 'yearly';

  @override
  String get knowledgeCopy117 => 'Your subscriptions will appear here';

  @override
  String get knowledgeCopy118 =>
      'We detect them from your Finance transactions automatically, or you can register one manually now.';

  @override
  String get knowledgeCopy119 => 'Register a subscription';

  @override
  String get knowledgeCopy120 => 'Edit subscription';

  @override
  String get knowledgeCopy121 => 'Platform';

  @override
  String get knowledgeCopy122 => 'Platform name (e.g. Coursera)';

  @override
  String get knowledgeCopy123 => 'Cost';

  @override
  String get knowledgeCopy124 => 'Currency';

  @override
  String get knowledgeCopy125 => 'Billing cycle';

  @override
  String get knowledgeCopy126 => 'Cost per cycle (e.g. 299.00)';

  @override
  String get knowledgeCopy127 => 'Currency (EGP)';

  @override
  String get knowledgeCopy128 => 'Next renewal date (optional)';

  @override
  String get knowledgeCopy129 => 'Pick a date';

  @override
  String get knowledgeCopy130 => 'Clear date';

  @override
  String get knowledgeCopy131 => 'Register';

  @override
  String get knowledgeCopy132 => 'Add a platform name.';

  @override
  String get knowledgeCopy133 => 'Enter a valid cost (e.g. 299.00).';

  @override
  String get knowledgeCopy134 =>
      'We couldn\'t register that. Check your connection and try again.';

  @override
  String get knowledgeCopy135 => 'Mark as cancelled';

  @override
  String knowledgeCopy136(String platform) {
    return 'Mark $platform as cancelled?';
  }

  @override
  String get knowledgeCopy137 =>
      'This only updates your library after you cancel with the provider.';

  @override
  String get knowledgeCopy138 => 'Mark as cancelled';

  @override
  String get knowledgeCopy139 =>
      'We couldn\'t save that subscription. Try again.';

  @override
  String get knowledgeCopy140 => 'Subscription updated.';

  @override
  String get knowledgeCopy141 => 'Cancelled';

  @override
  String get knowledgeCopy142 => 'Sync from Finance';

  @override
  String get knowledgeCopy143 => 'Syncing…';

  @override
  String knowledgeCopy144(String detected, String created) {
    return 'Finance checked — $detected detected, $created new.';
  }

  @override
  String get knowledgeCopy145 => 'We couldn\'t sync with Finance. Try again.';

  @override
  String knowledgeCopy146(String date) {
    return 'Last synced $date';
  }

  @override
  String get knowledgeCopy147 => 'Course added to your Owned shelf.';

  @override
  String get knowledgeCopy148 => 'Couldn\'t add the course. Try again.';

  @override
  String knowledgeCopy149(String minutesText) {
    return '$minutesText min';
  }

  @override
  String knowledgeCopy150(String minutesText) {
    return 'Used $minutesText min in the last 30 days.';
  }

  @override
  String get knowledgeCopy151 => 'Queue included course';

  @override
  String knowledgeCopy152(String valueText) {
    return 'Cancelling saves you $valueText a year.';
  }

  @override
  String get knowledgeCopy153 => 'How to cancel';

  @override
  String get knowledgeCopy154 => 'Couldn\'t queue the course. Try again.';

  @override
  String get knowledgeCopy155 => 'Included course added to your Owned shelf.';

  @override
  String knowledgeCopy156(String platform) {
    return 'How to cancel $platform';
  }

  @override
  String knowledgeCopy157(String platform, String valueText) {
    return 'To cancel, open the $platform app or website. Cancelling saves you $valueText a year.';
  }

  @override
  String get knowledgeCopy158 =>
      'What do you need to learn or buy? We check what you own and already pay for first.';

  @override
  String get knowledgeCopy159 =>
      'We check your library first, then your subscriptions, then free web options — and only then paid options.';

  @override
  String get knowledgeCopy160 => 'e.g. persuasion, pricing, chess';

  @override
  String get knowledgeCopy161 => 'Search';

  @override
  String get knowledgeCopy162 =>
      'Searching your library, subscriptions, and the web…';

  @override
  String get knowledgeCopy163 => 'Try';

  @override
  String get knowledgeCopy164 => 'We couldn\'t finish that search.';

  @override
  String get knowledgeCopy165 => 'Search is unavailable right now.';

  @override
  String get knowledgeCopy166 => 'You\'re offline.';

  @override
  String get knowledgeCopy167 => 'You\'ve reached today\'s search limit.';

  @override
  String get knowledgeCopy168 => 'That search is too long.';

  @override
  String get knowledgeCopy169 =>
      'The web search service is temporarily down. Your library and subscriptions still work — try again later.';

  @override
  String get knowledgeCopy170 => 'Reconnect, then try the search again.';

  @override
  String get knowledgeCopy171 =>
      'Try again tomorrow, or check your library directly.';

  @override
  String get knowledgeCopy172 => 'Shorten it to 200 characters or fewer.';

  @override
  String knowledgeCopy173(String query) {
    return 'Nothing matched “$query” yet.';
  }

  @override
  String get knowledgeCopy174 => 'Try a broader topic like \'pricing\'.';

  @override
  String get knowledgeCopy175 =>
      'Web results are limited right now — showing what we could check.';

  @override
  String get knowledgeCopy176 => 'Value-first result';

  @override
  String get knowledgeCopy177 => 'what you already own';

  @override
  String get knowledgeCopy178 => 'included in your subscriptions';

  @override
  String get knowledgeCopy179 => 'best free alternative';

  @override
  String get knowledgeCopy180 => 'best-value paid option';

  @override
  String get knowledgeCopy181 => 'Resolved';

  @override
  String knowledgeCopy182(String valueText) {
    return 'Start here — $valueText';
  }

  @override
  String get knowledgeCopy183 => 'Owned';

  @override
  String get knowledgeCopy184 => 'Included in your subscriptions';

  @override
  String get knowledgeCopy185 => 'Best free alternative';

  @override
  String get knowledgeCopy186 => 'Best paid option';

  @override
  String knowledgeCopy187(String provider, String valueText) {
    return 'Included in $provider (you already pay $valueText)';
  }

  @override
  String knowledgeCopy188(String price) {
    return 'Price: $price';
  }

  @override
  String knowledgeCopy189(String valueText) {
    return 'Self-Growth budget remaining: $valueText';
  }

  @override
  String get knowledgeCopy190 => 'Within this month\'s budget';

  @override
  String get knowledgeCopy191 => 'This would exceed this month\'s budget';

  @override
  String get knowledgeCopy192 =>
      'No purchase needed — your library and subscriptions already cover this.';

  @override
  String get knowledgeCopy193 => 'Copy link';

  @override
  String get knowledgeCopy194 => 'Link copied.';

  @override
  String get knowledgeCopy195 => 'Add to library';

  @override
  String get knowledgeCopy196 =>
      'Couldn\'t add that to your library. Try again.';

  @override
  String get knowledgeCopy197 => 'Added to your library.';

  @override
  String get knowledgeCopy198 => 'No link available';

  @override
  String get memoryInspectorCopy1 => 'Memory';

  @override
  String get memoryInspectorCopy2 =>
      'Review, pin, edit or forget what Laya remembers';

  @override
  String get memoryInspectorCopy3 => 'Loading your memory…';

  @override
  String get memoryInspectorCopy4 => 'Refreshing…';

  @override
  String get memoryInspectorCopy5 => 'Search your memory';

  @override
  String get memoryInspectorCopy6 => 'Clear search';

  @override
  String get memoryInspectorCopy7 => 'Current';

  @override
  String get memoryInspectorCopy8 => 'Historical';

  @override
  String get memoryInspectorCopy9 => 'All';

  @override
  String get memoryInspectorCopy10 => 'Deen';

  @override
  String get memoryInspectorCopy11 => 'Business';

  @override
  String get memoryInspectorCopy12 => 'Career';

  @override
  String get memoryInspectorCopy13 => 'Health';

  @override
  String get memoryInspectorCopy14 => 'Finance';

  @override
  String get memoryInspectorCopy15 => 'Family';

  @override
  String get memoryInspectorCopy16 => 'Growth';

  @override
  String get memoryInspectorCopy17 => 'No memories yet.';

  @override
  String get memoryInspectorCopy18 =>
      'Laya remembers facts as you use LifeOS — they\'ll appear here.';

  @override
  String get memoryInspectorCopy19 => 'Refresh';

  @override
  String memoryInspectorCopy20(String valueText) {
    return 'No results for \"$valueText\".';
  }

  @override
  String get memoryInspectorCopy21 =>
      'Try a different pillar or a shorter word.';

  @override
  String get memoryInspectorCopy22 =>
      'You\'re offline — showing your cached memory. It syncs when you reconnect.';

  @override
  String get memoryInspectorCopy23 => 'We couldn\'t load your memory.';

  @override
  String get memoryInspectorCopy24 => 'Check your connection and try again.';

  @override
  String get memoryInspectorCopy25 => 'Retry';

  @override
  String get memoryInspectorCopy26 => 'We couldn\'t finish that action.';

  @override
  String get memoryInspectorCopy27 => 'Pin';

  @override
  String get memoryInspectorCopy28 => 'Unpin';

  @override
  String get memoryInspectorCopy29 => 'Pinned';

  @override
  String get memoryInspectorCopy30 => 'Edit';

  @override
  String get memoryInspectorCopy31 => 'Delete';

  @override
  String get memoryInspectorCopy32 => 'Chat';

  @override
  String get memoryInspectorCopy33 => 'Room Mic';

  @override
  String get memoryInspectorCopy34 => 'Call';

  @override
  String get memoryInspectorCopy35 => 'Smart Glasses';

  @override
  String get memoryInspectorCopy36 => 'MCP Tool';

  @override
  String get memoryInspectorCopy37 => 'Usage Data';

  @override
  String memoryInspectorCopy38(String percent) {
    return 'Importance $percent%';
  }

  @override
  String memoryInspectorCopy39(String start) {
    return 'Since $start';
  }

  @override
  String memoryInspectorCopy40(String start, String valueText) {
    return 'Valid $start → $valueText';
  }

  @override
  String get memoryInspectorCopy41 => 'Superseded';

  @override
  String memoryInspectorCopy42(String successor) {
    return 'Replaced by: $successor';
  }

  @override
  String get memoryInspectorCopy43 => 'Replaced by a newer fact';

  @override
  String memoryInspectorCopy44(String used, String limit) {
    return 'Core memory $used / $limit tokens';
  }

  @override
  String memoryInspectorCopy45(String used) {
    return 'Core memory $used tokens';
  }

  @override
  String get memoryInspectorCopy46 => 'Core memory is full';

  @override
  String get memoryInspectorCopy47 => 'Edit memory';

  @override
  String get memoryInspectorCopy48 => 'Fact';

  @override
  String get memoryInspectorCopy49 => 'Pillar';

  @override
  String get memoryInspectorCopy50 => 'No pillar';

  @override
  String get memoryInspectorCopy51 => 'Importance (0–100%)';

  @override
  String get memoryInspectorCopy52 => 'Save';

  @override
  String get memoryInspectorCopy53 => 'Cancel';

  @override
  String get memoryInspectorCopy54 => 'Close';

  @override
  String get memoryInspectorCopy55 => 'Enter an importance between 0 and 100%.';

  @override
  String get memoryInspectorCopy56 => 'Write the fact first.';

  @override
  String get memoryInspectorCopy57 => 'Forget this memory?';

  @override
  String get memoryInspectorCopy58 =>
      'We\'ll delete this fact permanently. This can\'t be undone.';

  @override
  String get memoryInspectorCopy59 => 'Forget memory';

  @override
  String get memoryInspectorCopy60 =>
      'Your pinned core memory is full (800 tokens). Unpin a fact first.';

  @override
  String get memoryInspectorCopy61 => 'We couldn\'t update the pin. Try again.';

  @override
  String get memoryInspectorCopy62 =>
      'We couldn\'t delete the memory. Try again.';

  @override
  String get memoryInspectorCopy63 => 'We couldn\'t save the edit. Try again.';

  @override
  String get memoryInspectorCopy64 => 'Memory forgotten';

  @override
  String get memoryInspectorCopy65 => 'Undo';

  @override
  String get memoryInspectorCopy66 => 'Memory restored';

  @override
  String get memoryInspectorCopy67 => 'We couldn\'t restore the memory.';

  @override
  String get memoryInspectorCopy68 => 'Pin updated';

  @override
  String get memoryInspectorCopy69 => 'Changes saved';

  @override
  String get memoryInspectorCopy70 => 'Fact details';

  @override
  String get memoryInspectorCopy71 =>
      'Select a fact to see its source, history and actions.';

  @override
  String get memoryInspectorCopy72 => 'Source';

  @override
  String get memoryInspectorCopy73 => 'Excerpt';

  @override
  String get memoryInspectorCopy74 => 'From';

  @override
  String get memoryInspectorCopy75 => 'Captured on';

  @override
  String get memoryInspectorCopy76 => 'With';

  @override
  String get memoryInspectorCopy77 => 'History';

  @override
  String get memoryInspectorCopy78 => 'No earlier version of this fact.';

  @override
  String get memoryInspectorCopy79 => 'History isn\'t available right now.';

  @override
  String get memoryInspectorCopy80 => 'Supersedes';

  @override
  String get memoryInspectorCopy81 => 'Superseded by';

  @override
  String get memoryInspectorCopy82 => 'Current';

  @override
  String get memoryInspectorCopy83 => 'Historical';

  @override
  String get memoryInspectorCopy84 => 'Version';

  @override
  String get memoryInspectorCopy85 => 'A newer fact';

  @override
  String memoryInspectorCopy86(String shown, String total) {
    return 'Showing $shown of $total';
  }

  @override
  String get memoryInspectorCopy87 => 'Load more';

  @override
  String get memoryInspectorCopy88 => 'Loading more…';

  @override
  String get memoryInspectorCopy89 =>
      'We couldn\'t load more facts. Try again.';

  @override
  String get memoryInspectorCopy90 => 'Select';

  @override
  String get memoryInspectorCopy91 => 'Done';

  @override
  String memoryInspectorCopy92(String countText) {
    return '$countText selected';
  }

  @override
  String get memoryInspectorCopy93 => 'Pin selected';

  @override
  String get memoryInspectorCopy94 => 'Unpin selected';

  @override
  String get memoryInspectorCopy95 => 'Delete selected';

  @override
  String get memoryInspectorCopy96 => 'Forget selected memories?';

  @override
  String memoryInspectorCopy97(String countText) {
    return 'We\'ll delete $countText facts permanently. This can\'t be undone.';
  }

  @override
  String memoryInspectorCopy98(String countText) {
    return '$countText facts updated';
  }

  @override
  String get memoryInspectorCopy99 => 'We couldn\'t finish the bulk action.';

  @override
  String get memoryInspectorCopy100 => 'Clear';

  @override
  String get memoryInspectorCopy101 =>
      'Check the highlighted fields and try again.';

  @override
  String get memoryInspectorCopy102 => 'This fact no longer exists.';

  @override
  String get memoryInspectorCopy103 => 'The fact text is too long.';

  @override
  String get horizonCopy1 => 'Horizon';

  @override
  String get horizonCopy2 => 'Today';

  @override
  String get horizonCopy3 => 'Refresh';

  @override
  String get horizonCopy4 => 'Try again';

  @override
  String get horizonCopy5 => 'Connected';

  @override
  String get horizonCopy6 => 'Not connected';

  @override
  String get horizonCopy7 => 'Checking…';

  @override
  String get horizonCopy8 => 'Reconnect';

  @override
  String get horizonCopy9 => 'Manage calendars';

  @override
  String get horizonCopy10 => 'Calendars & connections';

  @override
  String get horizonCopy11 => 'Start from today’s Horizon';

  @override
  String get horizonCopy12 =>
      'Connect Google Calendar to see your busy blocks, prayer anchors, and today’s Highlight on one timeline.';

  @override
  String get horizonCopy13 =>
      'Connect Google Calendar or allow Apple Calendar to see your busy blocks, prayer anchors, and today’s Highlight on one timeline.';

  @override
  String get horizonCopy14 => 'Connect a calendar';

  @override
  String get horizonCopy15 => 'Your day is clear';

  @override
  String get horizonCopy16 =>
      'No blocks are scheduled today. Your prayer anchors and Highlight still shape the day.';

  @override
  String get horizonCopy17 => 'Horizon couldn’t load';

  @override
  String get horizonCopy18 =>
      'We couldn’t load your Horizon just now. Check your connection and try again.';

  @override
  String get horizonCopy19 => 'Offline — showing your last saved data';

  @override
  String horizonCopy20(String time) {
    return 'Updated $time';
  }

  @override
  String get horizonCopy21 => 'Loading your Horizon';

  @override
  String get horizonCopy22 => 'Today’s Highlight';

  @override
  String get horizonCopy23 => 'No Highlight locked yet.';

  @override
  String get horizonCopy24 => 'Prayer anchors';

  @override
  String get horizonCopy25 => 'Fajr';

  @override
  String get horizonCopy26 => 'Dhuhr';

  @override
  String get horizonCopy27 => 'Jumu’ah';

  @override
  String get horizonCopy28 => 'Asr';

  @override
  String get horizonCopy29 => 'Maghrib';

  @override
  String get horizonCopy30 => 'Isha';

  @override
  String get horizonCopy31 => 'Sleep';

  @override
  String get horizonCopy32 => 'Choose your city to see prayer anchors.';

  @override
  String get horizonCopy33 => 'Choose city';

  @override
  String get horizonCopy34 => 'Change city';

  @override
  String get horizonCopy35 =>
      'Couldn’t load prayer times right now. Try again.';

  @override
  String horizonCopy36(String name, String time) {
    return 'Next · $name $time';
  }

  @override
  String horizonCopy37(String span) {
    return '$span awake left';
  }

  @override
  String get horizonCopy38 => 'Today’s timeline';

  @override
  String get horizonCopy39 =>
      'Nothing is scheduled today. Add a block or enjoy the open space.';

  @override
  String get horizonCopy40 =>
      'Nothing is scheduled yet. Connect a calendar to bring in your blocks.';

  @override
  String get horizonCopy41 => 'All day';

  @override
  String get horizonCopy42 => 'Now';

  @override
  String get horizonCopy43 => 'LifeOS block';

  @override
  String get horizonCopy44 => 'External event';

  @override
  String get horizonCopy45 => 'Busy';

  @override
  String get horizonCopy46 => 'Proposed block';

  @override
  String get horizonCopy47 => 'Event details';

  @override
  String get horizonCopy48 => 'Location';

  @override
  String get horizonCopy49 => 'Notes';

  @override
  String get horizonCopy50 => 'Time';

  @override
  String get horizonCopy51 => 'Type';

  @override
  String get horizonCopy52 => 'Close';

  @override
  String get horizonCopy53 => 'Work';

  @override
  String get horizonCopy54 => 'Private';

  @override
  String get horizonCopy55 =>
      'ClickUp tasks appear here after a workspace is connected.';

  @override
  String get horizonCopy56 => 'Hide done';

  @override
  String get horizonCopy57 => 'Show done';

  @override
  String horizonCopy58(String title) {
    return 'Mark done: $title';
  }

  @override
  String get horizonCopy59 => 'Task marked done.';

  @override
  String get horizonCopy60 => 'Couldn’t complete the task. Try again.';

  @override
  String get horizonCopy61 => 'Log 25 min focus';

  @override
  String get horizonCopy62 => 'Focus time logged.';

  @override
  String get horizonCopy63 => 'Couldn’t log focus time. Try again.';

  @override
  String get horizonCopy64 => 'Overdue';

  @override
  String horizonCopy65(String valueText) {
    return 'Due $valueText';
  }

  @override
  String get horizonCopy66 => 'Screen time ledger';

  @override
  String get horizonCopy67 => 'Deep work';

  @override
  String get horizonCopy68 => 'Maintenance work';

  @override
  String get horizonCopy69 => 'Drift';

  @override
  String get horizonCopy70 =>
      'No tracked sessions yet today. Sessions you run in Today appear here.';

  @override
  String get horizonCopy71 => 'Focus session running';

  @override
  String get horizonCopy72 => 'Focus score';

  @override
  String get horizonCopy73 => 'Auto-Block Rules';

  @override
  String get horizonCopy74 =>
      'Choose which protected windows LifeOS may hold on your calendar for you. Everything else keeps asking for your approval first.';

  @override
  String horizonCopy75(String valueText) {
    return 'Auto-blocked events carry the $valueText tag so you can tell them apart at a glance.';
  }

  @override
  String get horizonCopy76 =>
      'Hold your locked Highlight window so meetings don’t land on it.';

  @override
  String get horizonCopy77 => 'Prayer time buffers';

  @override
  String get horizonCopy78 => 'Keep a quiet buffer around each prayer anchor.';

  @override
  String get horizonCopy79 => 'Wind-down protection';

  @override
  String get horizonCopy80 => 'Keep the time before sleep free of new blocks.';

  @override
  String horizonCopy81(String valueText) {
    return '$valueText min buffer';
  }

  @override
  String get horizonCopy82 => 'Reduce buffer by 5 minutes';

  @override
  String get horizonCopy83 => 'Add 5 minutes to buffer';

  @override
  String get horizonCopy84 => 'Couldn’t load Auto-Block Rules. Try again.';

  @override
  String get horizonCopy85 => 'Couldn’t save this rule. Try again.';

  @override
  String get horizonCopy86 =>
      'Auto-Block Rules aren’t available on this server yet. Your calendar stays on propose-and-ask.';

  @override
  String get horizonCopy87 => 'Google Calendar';

  @override
  String get horizonCopy88 =>
      'Connect Google Calendar to see your events and busy blocks here.';

  @override
  String get horizonCopy89 => 'Connect Google Calendar';

  @override
  String get horizonCopy90 => 'Opening Google…';

  @override
  String get horizonCopy91 =>
      'Finish signing in in your browser, then return here.';

  @override
  String get horizonCopy92 => 'Cancel';

  @override
  String get horizonCopy93 => 'Check connection';

  @override
  String horizonCopy94(String valueText) {
    return 'Connected as $valueText';
  }

  @override
  String horizonCopy95(String time) {
    return 'Last sync $time';
  }

  @override
  String get horizonCopy96 => 'Not synced yet';

  @override
  String get horizonCopy97 =>
      'Your Google connection expired. Reconnect to keep syncing.';

  @override
  String get horizonCopy98 => 'Disconnect Google Calendar';

  @override
  String get horizonCopy99 => 'Disconnect Google Calendar?';

  @override
  String get horizonCopy100 =>
      'LifeOS stops syncing your Google events. Blocks LifeOS already wrote to Google Calendar stay there.';

  @override
  String get horizonCopy101 => 'Keep connected';

  @override
  String get horizonCopy102 => 'Disconnect';

  @override
  String get horizonCopy103 => 'Google Calendar disconnected.';

  @override
  String get horizonCopy104 => 'Google Calendar connected.';

  @override
  String get horizonCopy105 =>
      'Couldn’t disconnect Google Calendar. Try again.';

  @override
  String get horizonCopy106 => 'Apple Calendar';

  @override
  String get horizonCopy107 =>
      'See your Apple Calendar busy blocks next to your day.';

  @override
  String get horizonCopy108 => 'Allow Apple Calendar access';

  @override
  String get horizonCopy109 => 'Apple Calendar is connected.';

  @override
  String get horizonCopy110 =>
      'We couldn’t access Apple Calendar. Turn on access in Settings to sync your events.';

  @override
  String get horizonCopy111 => 'Open Settings';

  @override
  String get horizonCopy112 =>
      'Apple Calendar sync is available on iPhone only for now.';

  @override
  String get horizonCopy113 =>
      'You did not grant access. Connect again whenever you are ready.';

  @override
  String get horizonCopy114 =>
      'This connection request is no longer valid. Start again.';

  @override
  String get horizonCopy115 => 'The connection request expired. Start again.';

  @override
  String get horizonCopy116 =>
      'Google Calendar isn’t configured on this server yet. Contact support or try again later.';

  @override
  String get horizonCopy117 => 'Google didn’t complete the sign-in. Try again.';

  @override
  String get horizonCopy118 => 'Check your connection, then try again.';

  @override
  String get horizonCopy119 => 'Couldn’t open the browser. Try again.';

  @override
  String get horizonCopy120 => 'Couldn’t connect Google Calendar. Try again.';

  @override
  String get settingsCopy1 => 'Settings';

  @override
  String get settingsCopy2 => 'Account';

  @override
  String get settingsCopy3 => 'Focus & Grace';

  @override
  String get settingsCopy4 => 'Appearance & Language';

  @override
  String get settingsCopy5 => 'Connectors';

  @override
  String get settingsCopy6 => 'Privacy & Security';

  @override
  String get settingsCopy7 => 'Data & Memory';

  @override
  String get settingsCopy8 => 'About';

  @override
  String get settingsCopy9 => 'Danger zone';

  @override
  String get settingsCopy10 => 'Not available';

  @override
  String settingsCopy11(String valueText) {
    return 'Signed in as $valueText';
  }

  @override
  String get settingsCopy12 => 'Sign out';

  @override
  String get settingsCopy13 => 'Sign out of LifeOS?';

  @override
  String get settingsCopy14 =>
      'You\'ll need to sign in again on this device. Your synced data stays safe in your account.';

  @override
  String get settingsCopy15 => 'Sign out';

  @override
  String get settingsCopy16 => 'Cancel';

  @override
  String get settingsCopy17 => 'Couldn\'t sign out. Try again.';

  @override
  String get settingsCopy18 =>
      'Your identity, active devices and signed-in session.';

  @override
  String get settingsCopy19 => 'Grace Mode';

  @override
  String get settingsCopy20 =>
      'Soften focus limits and blocking for one day without losing your momentum.';

  @override
  String get settingsCopy21 => 'On for today';

  @override
  String get settingsCopy22 => 'Off';

  @override
  String get settingsCopy23 => 'Grace Mode is on for today.';

  @override
  String get settingsCopy24 => 'Grace Mode is off.';

  @override
  String get settingsCopy25 => 'Couldn\'t update Grace Mode. Try again.';

  @override
  String get settingsCopy26 => 'Undo';

  @override
  String get settingsCopy27 => 'Prayer Auto-Pause';

  @override
  String get settingsCopy28 =>
      'Pause Laser Mode automatically when prayer time begins.';

  @override
  String get settingsCopy29 => 'On';

  @override
  String get settingsCopy30 => 'Couldn\'t update Prayer Auto-Pause. Try again.';

  @override
  String get settingsCopy31 => 'Prayer times location';

  @override
  String get settingsCopy32 =>
      'LifeOS stores this location with your account only to compute prayer times and pause Laser Mode on time. You can change it anytime.';

  @override
  String get settingsCopy33 => 'No location chosen yet';

  @override
  String get settingsCopy34 => 'Choose city';

  @override
  String get settingsCopy35 => 'Change city';

  @override
  String get settingsCopy36 => 'Prayer location';

  @override
  String get settingsCopy37 =>
      'Couldn\'t save your prayer location. Try again.';

  @override
  String get settingsCopy38 => 'Prayer location saved.';

  @override
  String get settingsCopy39 =>
      'Theme and language apply across the app and the Menu Bar popover.';

  @override
  String get settingsCopy40 => 'Google Calendar';

  @override
  String get settingsCopy41 => 'Connected';

  @override
  String get settingsCopy42 => 'Not connected';

  @override
  String get settingsCopy43 => 'Connect';

  @override
  String get settingsCopy44 => 'Reconnect';

  @override
  String get settingsCopy45 => 'Disconnect';

  @override
  String get settingsCopy46 => 'Couldn\'t load connector status. Try again.';

  @override
  String get settingsCopy47 => 'Couldn\'t start connecting. Try again.';

  @override
  String settingsCopy48(String name) {
    return 'Connect $name';
  }

  @override
  String get settingsCopy49 =>
      'Open this secure link in your browser to finish connecting your account.';

  @override
  String get settingsCopy50 => 'Copy link';

  @override
  String get settingsCopy51 => 'Link copied.';

  @override
  String get settingsCopy52 =>
      'This connector isn\'t available on your server yet.';

  @override
  String settingsCopy53(String name) {
    return 'Disconnect $name?';
  }

  @override
  String settingsCopy54(String name) {
    return 'LifeOS will stop syncing with $name until you reconnect it.';
  }

  @override
  String settingsCopy55(String name) {
    return '$name disconnected.';
  }

  @override
  String get settingsCopy56 => 'Biometric App Lock';

  @override
  String get settingsCopy57 => 'Face ID / Touch ID App Lock';

  @override
  String get settingsCopy58 => 'Fingerprint App Lock';

  @override
  String get settingsCopy59 => 'Touch ID App Lock';

  @override
  String get settingsCopy60 =>
      'Ask for your biometrics before opening LifeOS on this device.';

  @override
  String get settingsCopy61 =>
      'Ask for Face ID or Touch ID before opening LifeOS on this device.';

  @override
  String get settingsCopy62 =>
      'Ask for your fingerprint before opening LifeOS on this device.';

  @override
  String get settingsCopy63 =>
      'Ask for Touch ID before opening LifeOS on this device.';

  @override
  String get settingsCopy64 => 'Verify to lock LifeOS on this device.';

  @override
  String get settingsCopy65 => 'Couldn\'t update App Lock. Try again.';

  @override
  String get settingsCopy66 => 'Devices';

  @override
  String get settingsCopy67 =>
      'Sign in on your phone or Mac. Sign out any device you no longer use.';

  @override
  String get settingsCopy68 => 'This device';

  @override
  String settingsCopy69(String valueText) {
    return 'Last seen $valueText';
  }

  @override
  String get settingsCopy70 => 'Rename';

  @override
  String get settingsCopy71 => 'Rename device';

  @override
  String get settingsCopy72 => 'Device name';

  @override
  String get settingsCopy73 => 'Save';

  @override
  String get settingsCopy74 => 'Enter a device name.';

  @override
  String get settingsCopy75 => 'Couldn\'t save the device name. Try again.';

  @override
  String settingsCopy76(String name) {
    return 'Device renamed to $name.';
  }

  @override
  String get settingsCopy77 =>
      'No devices paired yet. Pair a Mac to see it here.';

  @override
  String get settingsCopy78 => 'We couldn\'t load your devices.';

  @override
  String get settingsCopy79 => 'Check your connection and try again.';

  @override
  String get settingsCopy80 => 'Active';

  @override
  String get settingsCopy81 => 'Signed out';

  @override
  String get settingsCopy82 => 'Sign out this device?';

  @override
  String settingsCopy83(String name) {
    return 'We\'ll sign «$name» out of your LifeOS account right away.';
  }

  @override
  String settingsCopy84(String name) {
    return '$name signed out.';
  }

  @override
  String settingsCopy85(String name) {
    return 'Couldn\'t sign «$name» out. Try again.';
  }

  @override
  String get settingsCopy86 => 'Mac';

  @override
  String get settingsCopy87 => 'iPhone / iPad';

  @override
  String get settingsCopy88 => 'Android device';

  @override
  String get settingsCopy89 => 'Windows device';

  @override
  String get settingsCopy90 => 'Device';

  @override
  String get settingsCopy91 => 'Export your data';

  @override
  String get settingsCopy92 =>
      'Save a JSON copy of everything in your account.';

  @override
  String settingsCopy93(String size, String records) {
    return 'About $size · $records records';
  }

  @override
  String get settingsCopy94 => 'Preparing your export…';

  @override
  String get settingsCopy95 => 'Your copy is ready';

  @override
  String settingsCopy96(String valueText) {
    return 'We saved a copy of your data to $valueText';
  }

  @override
  String get settingsCopy97 => 'Share';

  @override
  String get settingsCopy98 => 'Close';

  @override
  String get settingsCopy99 => 'Couldn\'t open the share sheet. Try again.';

  @override
  String get settingsCopy100 => 'We couldn\'t export your data. Try again.';

  @override
  String settingsCopy101(String records) {
    return 'Your export includes $records records in one JSON file.';
  }

  @override
  String get settingsCopy102 => 'Memory';

  @override
  String get settingsCopy103 =>
      'Review what Laya remembers and pin, edit or delete it.';

  @override
  String settingsCopy104(String countText) {
    return '$countText memories';
  }

  @override
  String settingsCopy105(String valueText) {
    return 'Version $valueText';
  }

  @override
  String get settingsCopy106 =>
      'LifeOS keeps your day anchored to one meaningful Highlight.';

  @override
  String get settingsCopy107 => 'Delete account forever';

  @override
  String get settingsCopy108 =>
      'Permanently deletes your account and every record linked to it.';

  @override
  String get settingsCopy109 =>
      'This permanently deletes your account and all of your data. It can\'t be undone.';

  @override
  String get settingsCopy110 => 'Delete account forever';

  @override
  String get settingsCopy111 => 'Deleting…';

  @override
  String get settingsCopy112 => 'We couldn\'t delete your account. Try again.';

  @override
  String get settingsCopy113 => 'We couldn\'t finish that action.';

  @override
  String get settingsCopy114 => 'Retry';

  @override
  String get settingsCopy115 =>
      'You\'re offline — showing your saved settings. Changes sync when you reconnect.';

  @override
  String get settingsCopy116 => 'We couldn\'t load your settings. Try again.';

  @override
  String get settingsCopy117 => 'That device no longer exists.';

  @override
  String get settingsCopy118 =>
      'You can\'t sign out the device you\'re using right now.';

  @override
  String get settingsCopy119 => 'Enter a valid device name.';

  @override
  String get settingsCopy120 =>
      'Grace Mode isn\'t available on your server yet.';

  @override
  String get settingsCopy121 =>
      'This connector isn\'t configured on your server yet.';

  @override
  String get settingsCopy122 =>
      'An export is already being prepared. Try again in a moment.';

  @override
  String get filmstripCopy1 => 'This month in memories';

  @override
  String get filmstripCopy2 => 'This week in memories';

  @override
  String get filmstripCopy3 => 'Week';

  @override
  String get filmstripCopy4 => 'Month';

  @override
  String get filmstripCopy5 =>
      'No memories yet. Close each day with one sentence — they gather here.';

  @override
  String get filmstripCopy6 =>
      'No memories yet. Close each day with one sentence — they gather here.';

  @override
  String get filmstripCopy7 => 'Add today\'s memory';

  @override
  String get filmstripCopy8 => 'Showing your saved month.';

  @override
  String get filmstripCopy9 => 'Showing your saved week.';

  @override
  String get filmstripCopy10 => 'The month didn\'t load.';

  @override
  String get filmstripCopy11 => 'The week didn\'t load.';

  @override
  String get filmstripCopy12 => 'Check your connection and try again.';

  @override
  String get filmstripCopy13 => 'Retry';

  @override
  String get filmstripCopy14 => 'Today';

  @override
  String get filmstripCopy15 => 'No memory for this day.';

  @override
  String get filmstripCopy16 => 'Energy';

  @override
  String get filmstripCopy17 => 'Focus';

  @override
  String filmstripCopy18(String label, String valueText) {
    return '$label $valueText of 5';
  }

  @override
  String get filmstripCopy19 => 'Photo attached';

  @override
  String get filmstripCopy20 => 'Memory photo';

  @override
  String get filmstripCopy21 => 'Close';

  @override
  String prayerCopy1(String name, String time) {
    return 'Next · $name in $time';
  }

  @override
  String prayerCopy2(String name) {
    return '$name is now';
  }

  @override
  String get prayerCopy3 => 'Today\'s prayer times';

  @override
  String get prayerCopy4 => 'Hide prayer times';

  @override
  String get prayerCopy5 => 'Next';

  @override
  String get prayerCopy6 => 'Upcoming';

  @override
  String get prayerCopy7 => 'Passed';

  @override
  String prayerCopy8(String name, String time, String status) {
    return '$name, $time, $status';
  }

  @override
  String get prayerCopy9 => 'Sleep';

  @override
  String get prayerCopy10 => 'Search cities';

  @override
  String get prayerCopy11 => 'Current';

  @override
  String get prayerCopy12 => 'Cancel';

  @override
  String get prayerCopy13 => 'No cities match your search.';

  @override
  String get prayerCopy14 => 'Couldn\'t save that city. Try again.';

  @override
  String get prayerCopy15 => 'Calculation method';

  @override
  String get prayerCopy16 => 'Egyptian General Authority';

  @override
  String get prayerCopy17 => 'ISNA — North America';

  @override
  String get prayerCopy18 => 'Muslim World League';

  @override
  String get prayerCopy19 => 'Umm al-Qura';

  @override
  String get prayerCopy20 =>
      'Your city stays on this device unless you allow prayer pauses in Settings.';

  @override
  String get prayerCopy21 => 'Couldn\'t save that method. Try again.';

  @override
  String get settingsClickupConnectTitle => 'Connect ClickUp';

  @override
  String get settingsClickupConnectIntro =>
      'Paste a ClickUp personal API token to sync your workspace tasks. In ClickUp, open Settings → Apps → Generate API token.';

  @override
  String get settingsClickupTokenLabel => 'Personal API token';

  @override
  String get settingsClickupTokenHelper =>
      'Encrypted on your server and never shown again.';

  @override
  String get settingsClickupTokenRequired =>
      'Paste your ClickUp API token first.';

  @override
  String get settingsClickupDiscoverCta => 'Find workspaces';

  @override
  String get settingsClickupDiscoverFailed =>
      'Couldn\'t read your ClickUp workspaces. Check the token and try again.';

  @override
  String get settingsClickupNoTeams =>
      'No ClickUp workspaces were found for this token.';

  @override
  String get settingsClickupSelectTitle => 'Choose what to sync';

  @override
  String get settingsClickupTeamLabel => 'Workspace';

  @override
  String get settingsClickupListsLabel => 'Lists to sync';

  @override
  String get settingsClickupNoLists => 'This workspace has no lists to sync.';

  @override
  String get settingsClickupListsRequired => 'Pick at least one list.';

  @override
  String get settingsClickupTagLabel => 'Where should these tasks appear?';

  @override
  String get settingsClickupPillarLabel => 'Life pillar';

  @override
  String get settingsClickupConnectFailed =>
      'Couldn\'t connect ClickUp. Try again in a moment.';

  @override
  String get settingsClickupConnectedSnack => 'ClickUp connected.';

  @override
  String get settingsClickupBack => 'Back';

  @override
  String get settingsConnectorAdd => 'Add connection';

  @override
  String get settingsConnectorRefresh => 'Refresh connection status';

  @override
  String get settingsConnectorSyncNow => 'Sync now';

  @override
  String get settingsConnectorSynced => 'ClickUp synced.';

  @override
  String get settingsConnectorSyncFailed =>
      'Couldn\'t sync ClickUp. Try again.';

  @override
  String get settingsGoogleConnectWaiting =>
      'Finish signing in with Google in your browser. This closes automatically when the account is connected.';

  @override
  String get settingsGoogleConnectLaunchFailed =>
      'Couldn\'t open the browser. Copy this link and open it manually.';

  @override
  String get settingsGoogleConnectSuccess => 'Google Calendar connected.';
}
