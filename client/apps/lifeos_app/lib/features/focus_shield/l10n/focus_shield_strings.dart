/// Feature-local bilingual copy for the Focus Shield bypass flow (EN/AR).
///
/// Kept inside `lib/features/focus_shield/` so the TASK-105 Allowed PR Scope
/// stays exact (the shared `lib/l10n/*.arb` files belong to other tasks) —
/// the same convention as `menubar_strings.dart` (Doc 01 §8-11).
///
/// Arabic copy follows T-P6-07 (SCREEN_RESEARCH Chapter 4 §7.3 rows 54–62):
/// calm, blame-free wording, consistent Highlight term («مهمة اليوم»),
/// localized Friction Audit sentence and honest non-iOS/unavailable states.
library;

import 'package:lifeos_app/features/focus_shield/domain/bypass.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Focus Shield copy in both supported languages.
class FocusShieldStrings {
  const FocusShieldStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory FocusShieldStrings.of(BuildContext context) => FocusShieldStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Explicit locale constructor (used by unit tests and non-widget callers).
  const FocusShieldStrings.forLanguage({required this.isArabic});

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Screen title.
  String get title => _t('Focus Shield', 'درع التركيز');

  /// Calm loading line under the shimmer.
  String get loadingMessage =>
      _t('Preparing your options…', 'جارٍ تحضير خياراتك…');

  /// Empty state title when nothing is shielded.
  String get emptyTitle =>
      _t('Nothing is blocked right now', 'لا شيء محجوب الآن');

  /// Empty state guidance (iOS idle: choose what the shield blocks during
  /// Laser Mode).
  String get emptyMessage => _t(
    'Choose the apps the shield will block during Laser Mode.',
    'اختر التطبيقات التي سيحجبها الدرع أثناء وضع الليزر.',
  );

  /// Guidance when FamilyControls authorization is still missing.
  String get notAuthorizedMessage => _t(
    'Open Settings and give LifeOS Screen Time access so it can protect '
        'your focus.',
    'افتح الإعدادات وامنح LifeOS صلاحية «وقت الشاشة» ليحمي تركيزك.',
  );

  /// Empty state CTA (opens the native app/domain picker on iOS).
  String get emptyCta =>
      _t('Choose apps to shield', 'اختر التطبيقات التي سيحجبها الدرع');

  /// Non-iOS unavailable title (T-P6-07 row 59).
  String get unavailableTitle => _t(
    'App blocking is only available on iPhone',
    'حماية التطبيقات متاحة على iPhone فقط',
  );

  /// Non-iOS unavailable message (honest: Laser Mode still works here).
  String get unavailableMessage => _t(
    'Laser Mode still works on this device.',
    'وضع الليزر يعمل على هذا الجهاز.',
  );

  /// Quiet back action for the non-iOS unavailable face.
  String get backLabel => _t('Back', 'رجوع');

  /// Disabled state title: iOS Release builds waiting for Apple's Family
  /// Controls (Distribution) approval.
  String get disabledTitle => _t(
    'App blocking is not available in this version yet',
    'حماية التطبيقات غير متاحة في هذه النسخة بعد',
  );

  /// Disabled state guidance while Apple reviews the entitlement request.
  String get disabledMessage => _t(
    'App blocking turns on in a future update; Laser Mode still works as '
        'usual.',
    'حماية التطبيقات غير متاحة في هذه النسخة بعد؛ وضع الليزر يعمل كما هو.',
  );

  /// Subtle pending-sync banner while bypass entries wait on-device.
  String get offlineBanner => _t(
    'Saved on this device — waiting to sync',
    'محفوظ على هذا الجهاز — بانتظار المزامنة',
  );

  /// Truthful pending banner naming the queued count (EN/AR plurals).
  String offlineBannerCount(int count) {
    if (count <= 0) return offlineBanner;
    if (isArabic) {
      if (count == 1) {
        return 'حُفظ حدث تجاوز واحد على هذا الجهاز — بانتظار المزامنة';
      }
      if (count == 2) {
        return 'حُفظ حدثان على هذا الجهاز — بانتظار المزامنة';
      }
      if (count <= 10) {
        return 'حُفظت $count أحداث تجاوز على هذا الجهاز — بانتظار المزامنة';
      }
      return 'حُفظ $count حدث تجاوز على هذا الجهاز — بانتظار المزامنة';
    }
    return count == 1
        ? '1 bypass event saved on this device — waiting to sync'
        : '$count bypass events saved on this device — waiting to sync';
  }

  /// Manual drain action next to the pending banner.
  String get syncNow => _t('Sync now', 'مزامنة الآن');

  /// Calm note when a manual sync attempt could not reach the backend.
  String get syncFailed => _t(
    "Couldn't sync yet — still saved on this device.",
    'تعذّرت المزامنة الآن — ما زال محفوظًا على جهازك.',
  );

  /// Calm confirmation after a successful manual sync.
  String get syncDone => _t('Synced', 'تمت المزامنة');

  /// Error state title (wired into the real error face).
  String get errorTitle =>
      _t("Couldn't prepare the Focus Shield", 'تعذّر تجهيز درع التركيز');

  /// Error state guidance.
  String get errorMessage => _t(
    'Try again — your session is still running.',
    'أعد المحاولة — جلستك ما زالت مستمرة.',
  );

  /// Retry action label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Channel sheet heading (calm, blame-free).
  String get channelTitle =>
      _t('Need to get past the shield?', 'هل تحتاج إلى تجاوز الحماية؟');

  /// Channel sheet guidance.
  String get channelMessage => _t(
    'Choose the way that fits your need right now.',
    'اختر الطريقة الأقرب لحاجتك الآن.',
  );

  /// Channel A title (Doc 02 §2.3; 3 minutes = 180 seconds).
  String get channelThermalTitle => _t('Wait 3 minutes', 'انتظر 3 دقائق');

  /// Channel A description (honest: the timer does not unlock by itself).
  String get channelThermalBody => _t(
    'A calm timer — when it ends, choose: return to your Highlight or '
        'another way.',
    'مؤقّت هادئ — بعد انتهائه اختر: العودة إلى مهمتك أو طريقة أخرى.',
  );

  /// Channel B title (Doc 02 §2.3).
  String get channelFrictionTitle =>
      _t('Put your intention in one sentence', 'اكتب نيّتك بجملة واحدة');

  /// Channel B description.
  String get channelFrictionBody => _t(
    'Complete the three-part sentence before continuing.',
    'أكمل الجملة الثلاثية قبل المتابعة.',
  );

  /// Channel C title (Doc 02 §2.3).
  String get channelEmergencyTitle =>
      _t('Emergency 5-minute exception', 'استثناء طارئ لمدة 5 دقائق');

  /// Channel C description.
  String get channelEmergencyBody => _t(
    'Unlocks right away after you pick a reason.',
    'فتح فوري بعد اختيار السبب.',
  );

  /// Quiet action returning to the Previous screen (the Highlight).
  String get returnToFocus => _t('Return to focus', 'العودة إلى التركيز');

  /// Thermal delay screen title.
  String get thermalTitle => _t('Wait 3 minutes', 'انتظر 3 دقائق');

  /// Thermal delay guidance.
  String get thermalBody => _t(
    'Breathe calmly. Nothing needs to be done right now.',
    'تنفّس بهدوء. لا شيء يستدعي أن تفعله الآن.',
  );

  /// Quiet cancel action while the thermal timer runs.
  String get thermalCancel => _t('Cancel', 'إلغاء');

  /// Thermal completion title (shown when the 180 seconds elapsed).
  String get thermalDoneTitle =>
      _t('The three minutes passed', 'انتهت الثلاث دقائق');

  /// Thermal completion guidance.
  String get thermalDoneBody => _t(
    'How do you feel now? Return to your Highlight, or pick another way.',
    'كيف تشعر الآن؟ عُد إلى مهمتك، أو اختر طريقة أخرى.',
  );

  /// Secondary action on the thermal-complete step.
  String get thermalOtherWay => _t('Choose another way', 'اختر طريقة أخرى');

  /// Thermal countdown with tabular mm:ss.
  String thermalRemaining(int seconds) =>
      formatRemaining(Duration(seconds: seconds < 0 ? 0 : seconds));

  /// Formats a duration as tabular mm:ss (used by the thermal timer and the
  /// granted countdown).
  String formatRemaining(Duration duration) {
    final total = duration.isNegative ? 0 : duration.inSeconds;
    final minutes = total ~/ 60;
    final rest = total % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = rest.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  /// Friction audit title.
  String get frictionTitle => _t('Intentionality check', 'تدقيق النيّة');

  /// Friction audit instruction (complete the three-part sentence).
  String get frictionInstruction => _t(
    'Complete: I am ending my focus on ___ to open ___ because ___.',
    'أكمل: أنا أُنهي تركيزي على ___ لأفتح ___ لأن ___.',
  );

  /// The mandated sentence pattern in the active language (Doc 02 §2.3
  /// channel B, T-P6-07 row 56).
  String get frictionTemplate => frictionTemplateFor(isArabic ? 'ar' : 'en');

  /// Guided field: the Highlight the user is stepping away from.
  String get frictionHighlightLabel =>
      _t('Highlight you are stepping away from', 'مهمة اليوم التي تتركها');

  /// Guided field: the app about to be opened.
  String get frictionAppLabel =>
      _t('App you are about to open', 'التطبيق الذي ستفتحه');

  /// Guided field: the honest reason.
  String get frictionReasonLabel => _t('Your honest reason', 'سببك بصدق');

  /// Composes the preview sentence from the guided fields.
  String frictionPreview(FrictionStatementParts parts) =>
      frictionSentence(parts, languageCode: isArabic ? 'ar' : 'en');

  /// Per-field validation copy for a missing guided field.
  String frictionFieldError(FrictionField field) => switch (field) {
    FrictionField.highlight => _t(
      'Write the Highlight you are stepping away from.',
      'اكتب مهمة اليوم التي تتركها.',
    ),
    FrictionField.app => _t(
      'Write the app you are about to open.',
      'اكتب التطبيق الذي ستفتحه.',
    ),
    FrictionField.reason => _t(
      'Write your honest reason.',
      'اكتب سببك بصدق.',
    ),
  };

  /// Input label for the legacy free-text friction statement.
  String get frictionFieldLabel => _t('Your sentence', 'جملتك');

  /// Inline validation copy.
  String get frictionError => _t(
    'Finish the sentence in all three parts to continue.',
    'أكمل الجملة بأجزائها الثلاثة للمتابعة.',
  );

  /// Primary continue action.
  String get continueLabel => _t('Continue', 'متابعة');

  /// Shown while the native unlock is in flight for a valid sentence.
  String get frictionSubmittingLabel => _t('Unlocking…', 'جارٍ الفتح…');

  /// Emergency reason sheet title.
  String get reasonTitle =>
      _t('Emergency 5-Minute Exception', 'استثناء طارئ لمدة 5 دقائق');

  /// Emergency reason sheet guidance.
  String get reasonSubtitle => _t(
    "Pick the reason closest to the truth — we'll show it in your weekly "
        'review.',
    'اختر السبب الأقرب للحقيقة — سنعرضه في مراجعتك الأسبوعية.',
  );

  /// Reason: Family.
  String get reasonFamily => _t('Family', 'العائلة');

  /// Reason: Urgent Work.
  String get reasonUrgentWork => _t('Urgent Work', 'عمل عاجل');

  /// Reason: Financial.
  String get reasonFinancial => _t('Financial', 'مالي');

  /// Reason: Boredom/Bypass (named honestly for the weekly review).
  String get reasonBoredomBypass => _t('Boredom or impulse', 'ملل أو اندفاع');

  /// Inline validation copy when no reason is picked.
  String get reasonError =>
      _t('Choose a reason to continue.', 'اختر سببًا للمتابعة.');

  /// Confirm action for the emergency pass.
  String get unlockForFive =>
      _t('Unlock the shield for 5 minutes', 'افتح الدرع 5 دقائق');

  /// Shown while the native unlock is in flight.
  String get grantingLabel => _t('Unlocking…', 'جارٍ الفتح…');

  /// Granted title.
  String get grantedTitle =>
      _t('Shield cleared for 5 minutes', 'فُتح الدرع لمدة 5 دقائق');

  /// Granted body naming the logged reason and the live countdown.
  String grantedBody(String reasonLabel, {String? remaining}) {
    if (remaining == null) {
      return _t(
        'Reason logged: $reasonLabel. The shield returns in 05:00.',
        'سجّلنا السبب: $reasonLabel. يعود الدرع خلال 05:00.',
      );
    }
    return _t(
      'Reason logged: $reasonLabel. The shield returns in $remaining.',
      'سجّلنا السبب: $reasonLabel. يعود الدرع خلال $remaining.',
    );
  }

  /// Granted body for a Friction Audit unlock.
  String grantedFrictionBody({String? remaining}) {
    final label = remaining ?? formatRemaining(emergencyPassDuration);
    return _t(
      'Sentence logged. The shield returns in $label.',
      'سجّلنا جملتك. يعود الدرع خلال $label.',
    );
  }

  /// Quiet close action on the granted face (returns to focus; the bare
  /// «تم» was flagged in T-P6-07 row 57).
  String get doneLabel => _t('Return to focus', 'العودة إلى التركيز');

  /// Grant failure title.
  String get grantFailedTitle =>
      _t("Couldn't clear the shield", 'تعذّر فتح الدرع');

  /// Grant failure guidance.
  String get grantFailedMessage => _t(
    'Your shield is still protecting focus. Try again.',
    'درعك ما زال يحمي تركيزك. أعد المحاولة.',
  );

  /// Screen-reader label for the channel option cards.
  String channelSemanticsLabel(String title, String body) => '$title. $body';

  // --- TASK-107 / T-W4-03: Drift Interceptor Banner + prayer pause copy ---

  /// Drift banner header (T-P6-07 row 60: «شرود في التركيز»).
  String get driftBannerTitle => _t('Focus drifted', 'شرود في التركيز');

  /// Attribution under the Anti-Vision quote.
  String get antiVisionAttribution =>
      _t("From the future you don't want", 'من مستقبلك الذي لا تريده');

  /// Highlight line inside the banner.
  String driftHighlightLine(String title) =>
      _t('Highlight: $title', 'مهمة اليوم: $title');

  /// Drift summary naming the drifted minutes (and domain when known).
  String driftSummary(int minutes, String? domain) {
    final safeMinutes = minutes < 0 ? 0 : minutes;
    final hasDomain = domain != null && domain.trim().isNotEmpty;
    if (isArabic) {
      final unit = switch (safeMinutes) {
        1 => 'دقيقة واحدة',
        2 => 'دقيقتين',
        >= 3 && <= 10 => '$safeMinutes دقائق',
        _ => '$safeMinutes دقيقة',
      };
      return hasDomain
          ? 'أمضيت $unit في شرود على ${domain.trim()}.'
          : 'أمضيت $unit في شرود في التركيز.';
    }
    final unit = safeMinutes == 1 ? '1 minute' : '$safeMinutes minutes';
    return hasDomain
        ? 'You spent $unit drifting on ${domain.trim()}.'
        : 'You spent $unit drifting.';
  }

  /// Remaining Highlight time line inside the banner.
  String driftRemaining(String label) =>
      _t('Highlight ends in $label', 'تنتهي مهمة اليوم خلال $label');

  /// Drift banner dismiss action (close icon).
  String get driftDismiss => _t('Not now', 'ليس الآن');

  /// Screen-reader label for the dismiss control.
  String get driftDismissSemantics =>
      _t('Dismiss the drift banner', 'إغلاق لافتة الشرود');

  /// Primary banner CTA (closes the tab and resumes the Highlight).
  String get closeTabAndResume =>
      _t('Close Tab & Resume Highlight', 'أغلق التبويب واستأنف مهمة اليوم');

  /// Secondary banner CTA: resume focus without closing the tab.
  String get returnToFocusOnly =>
      _t('Return to focus only', 'العودة إلى التركيز فقط');

  /// Resume-only CTA (used by the Empty and Offline faces).
  String get resumeHighlight => _t('Resume Highlight', 'استأنف مهمة اليوم');

  /// Empty face title when no Anti-Vision narrative exists.
  String get driftEmptyTitle => _t(
    "Your Anti-Vision isn't captured yet",
    'لم تضف مستقبلك الذي لا تريده بعد',
  );

  /// Empty face guidance (points to Future Self instead of onboarding).
  String get driftEmptyMessage => _t(
    'Add it in Future Self so these moments remind you what matters.',
    'أضفه في «ذاتي المستقبلية» لتذكّرك هذه اللحظات بما يهمّك.',
  );

  /// Empty face secondary CTA (opens Future Self).
  String get driftEmptyCta =>
      _t('Add it in Future Self', 'أضفه في «ذاتي المستقبلية»');

  /// Offline/Cached face banner.
  String get driftOfflineBanner => _t(
    'Showing your last saved focus state.',
    'نعرض آخر حالة تركيز محفوظة.',
  );

  /// Error face title.
  String get driftErrorTitle =>
      _t("Couldn't load your focus state", 'تعذّر تحميل حالة تركيزك');

  /// Error face guidance (calm, human-readable).
  String get driftErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Retry action on the Error face.
  String get driftRetry => _t('Try again', 'أعد المحاولة');

  /// Calm inline error when closing the frontmost tab failed.
  String get driftCloseTabFailed => _t(
    "Couldn't close the tab — close it yourself, then return to focus.",
    'تعذّر إغلاق التبويب — أغلقه بنفسك ثم عد إلى التركيز.',
  );

  /// Calm inline error when resuming Laser Mode failed.
  String get driftStartFailed => _t(
    "Couldn't resume Laser Mode. Try again.",
    'تعذّر استئناف وضع الليزر. أعد المحاولة.',
  );

  /// Quiet confirmation after returning to focus.
  String get driftResumed => _t('Laser Mode resumed', 'استؤنف وضع الليزر');

  /// Preview note when the banner is hidden (no incomplete Highlight).
  String get driftPreviewHidden => _t(
    'The banner appears only while today’s Highlight is incomplete.',
    'تظهر اللافتة فقط أثناء بقاء مهمة اليوم غير مكتملة.',
  );

  /// Screen-reader label for the drift banner card.
  String driftBannerSemanticsLabel(String title) =>
      _t('$title banner', 'لافتة $title');

  // --- T-W4-02 / T-W4-03: Focus Shield settings entry + prayer pause ---

  /// Settings row title for the Focus Shield controls.
  String get settingsTitle => _t('Focus Shield', 'درع التركيز');

  /// Settings row subtitle (platform-gated copy).
  String get settingsSubtitle => _t(
    'Shield distracting apps during Laser Mode and review bypass options.',
    'احجب التطبيقات المشتّتة أثناء وضع الليزر وراجع خيارات التجاوز.',
  );

  /// Settings row subtitle on non-iOS (transparent about availability).
  String get settingsSubtitleUnsupported => _t(
    'App blocking is only available on iPhone. Laser Mode works here.',
    'حماية التطبيقات متاحة على iPhone فقط. وضع الليزر يعمل هنا.',
  );

  /// Settings row for reopening/testing the drift banner.
  String get settingsDriftTitle => _t('Drift banner', 'لافتة الشرود');

  /// Settings row subtitle for the drift banner.
  String get settingsDriftSubtitle => _t(
    'Preview the reminder that interrupts drifting on macOS.',
    'عاين التذكير الذي يقطع الشرود على macOS.',
  );

  /// Prayer auto-pause toggle title.
  String get prayerAutoPauseTitle =>
      _t('Pause for prayer', 'إيقاف مؤقت للصلاة');

  /// Prayer auto-pause toggle subtitle.
  String get prayerAutoPauseSubtitle => _t(
    'Pause Laser Mode automatically at each Adhan.',
    'أوقف وضع الليزر تلقائيًا عند كل أذان.',
  );

  /// Explicit consent prompt shown before the city coordinates are shared
  /// with the backend for the Adhan pause job.
  String get prayerLocationConsentTitle =>
      _t('Share your city for prayer pauses?', 'مشاركة مدينتك لإيقاف الصلاة؟');

  /// Consent body (names exactly what is uploaded).
  String get prayerLocationConsentBody => _t(
    'We send your chosen city’s coordinates to LifeOS so Laser Mode can pause '
        'at Adhan even while the phone is locked. You can turn this off any '
        'time.',
    'نرسل إحداثيات مدينتك المختارة إلى LifeOS ليوقف وضع الليزر تلقائيًا عند '
        'الأذان حتى والشاشة مقفلة. يمكنك إيقاف ذلك في أي وقت.',
  );

  /// Consent allow action.
  String get consentAllow => _t('Allow', 'سماح');

  /// Consent decline action.
  String get consentNotNow => _t('Not now', 'ليس الآن');

  /// Prayer auto-pause acknowledgement (used by tests + callers).
  String get prayerPausedLabel =>
      _t('Paused for prayer', 'متوقف مؤقتًا للصلاة');

  /// Calm note when the auto-pause setting could not reach the server yet.
  String get prayerSyncDeferred => _t(
    "Saved on this device — LifeOS will sync it when you're online.",
    'حُفظ على هذا الجهاز — ستزامنه LifeOS عند عودة الاتصال.',
  );

  /// Inline error when the auto-pause setting could not be updated.
  String get prayerSettingsFailed => _t(
    "Couldn't update Pause for prayer. Try again.",
    'تعذّر تحديث إيقاف الصلاة. حاول مرة أخرى.',
  );
}
