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
  String get tabReservedMessage =>
      'This space is reserved — its module ships in a later task.';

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
}
