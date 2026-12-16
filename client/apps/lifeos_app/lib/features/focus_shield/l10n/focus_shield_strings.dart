/// Feature-local bilingual copy for the Focus Shield bypass flow (EN/AR).
///
/// Kept inside `lib/features/focus_shield/` so the TASK-105 Allowed PR Scope
/// stays exact (the shared `lib/l10n/*.arb` files belong to other tasks) —
/// the same convention as `menubar_strings.dart` (Doc 01 §8-11).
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

  /// Empty state guidance.
  String get emptyMessage => _t(
    'Start Laser Mode from Today to shield the apps you chose.',
    'ابدأ وضع الليزر من «اليوم» لحجب التطبيقات التي اخترتها.',
  );

  /// Guidance when FamilyControls authorization is still missing.
  String get notAuthorizedMessage => _t(
    'Allow Screen Time access in iOS Settings to shield apps during Laser '
        'Mode.',
    'اسمح بالوصول إلى وقت الشاشة من إعدادات iOS لحجب التطبيقات أثناء وضع '
        'الليزر.',
  );

  /// Empty state CTA (opens the native app/domain picker on iOS).
  String get emptyCta => _t('Choose apps to shield', 'اختر التطبيقات المحمية');

  /// Disabled state title: iOS Release builds waiting for Apple's Family
  /// Controls (Distribution) approval.
  String get disabledTitle =>
      _t('Focus Shield is coming soon', 'درع التركيز قريباً');

  /// Disabled state guidance while Apple reviews the entitlement request.
  String get disabledMessage => _t(
    'Focus Shield is awaiting Apple’s approval of the Family Controls '
        'entitlement. Laser Mode still works — app blocking turns on in a '
        'future update once Apple approves it.',
    'درع التركيز بانتظار موافقة آبل على صلاحية Family Controls. وضع الليزر '
        'يعمل كما هو — سيُفعَّل حجب التطبيقات في تحديث قادم بعد موافقة آبل.',
  );

  /// Subtle Offline/Cached banner while bypass entries wait on-device.
  String get offlineBanner => _t(
    'Saved on this device — queued for backend sync',
    'محفوظ على هذا الجهاز — بانتظار المزامنة مع الخادم',
  );

  /// Error state title.
  String get errorTitle => _t(
    "We couldn't load your shield options",
    'تعذّر تحميل خيارات الدرع',
  );

  /// Error state guidance.
  String get errorMessage => _t(
    'Try again — your focus session is still safe.',
    'حاول مرة أخرى — جلسة تركيزك ما زالت محفوظة.',
  );

  /// Retry action label.
  String get retry => _t('Retry', 'إعادة المحاولة');

  /// Channel sheet heading.
  String get channelTitle => _t('Breaking focus?', 'هل ستكسر التركيز؟');

  /// Channel sheet guidance.
  String get channelMessage => _t(
    'Choose how you want to pass the shield.',
    'اختر الطريقة التي تريد بها تجاوز الدرع.',
  );

  /// Channel A title (Doc 02 §2.3).
  String get channelThermalTitle =>
      _t('Take a 180-second pause', 'خذ استراحة 180 ثانية');

  /// Channel A description.
  String get channelThermalBody => _t(
    'A blank timer — wait it out, or return to your Highlight.',
    'مؤقّت فارغ — انتظر حتى ينتهي، أو ارجع إلى إنجازك.',
  );

  /// Channel B title (Doc 02 §2.3).
  String get channelFrictionTitle =>
      _t("Write why you're breaking focus", 'اكتب سبب كسر التركيز');

  /// Channel B description.
  String get channelFrictionBody => _t(
    'Type the full sentence before you continue.',
    'اكتب الجملة كاملة قبل المتابعة.',
  );

  /// Channel C title (Doc 02 §2.3).
  String get channelEmergencyTitle =>
      _t('Emergency 5-minute pass', 'تصريح طارئ 5 دقائق');

  /// Channel C description.
  String get channelEmergencyBody => _t(
    'Immediate unlock — you choose a reason first.',
    'فتح فوري — اختر السبب أولًا.',
  );

  /// Quiet action returning to the Previous screen (the Highlight).
  String get returnToFocus => _t('Return to focus', 'العودة إلى التركيز');

  /// Thermal delay screen title.
  String get thermalTitle => _t('Pause for 180 seconds', 'توقّف 180 ثانية');

  /// Thermal delay guidance.
  String get thermalBody => _t(
    'Breathe. Nothing needs to happen right now.',
    'تنفّس. لا شيء يستدعي التسرّع الآن.',
  );

  /// Thermal countdown with tabular mm:ss.
  String thermalRemaining(int seconds) {
    final clamped = seconds < 0 ? 0 : seconds;
    final minutes = clamped ~/ 60;
    final rest = clamped % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = rest.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  /// Friction audit title.
  String get frictionTitle => _t('Intentionality check', 'تدقيق النيّة');

  /// Friction audit instruction.
  String get frictionInstruction => _t(
    'Type the sentence with your Highlight, the app and your reason:',
    'اكتب الجملة متضمنًا إنجازك والتطبيق وسببك:',
  );

  /// The mandated sentence pattern (Doc 02 §2.3 channel B).
  String get frictionTemplate => frictionStatementTemplate;

  /// Input label for the friction statement.
  String get frictionFieldLabel => _t('Your sentence', 'جملتك');

  /// Inline validation copy.
  String get frictionError => _t(
    'Finish the sentence in all three parts to continue.',
    'أكمل الجملة بأجزائها الثلاثة للمتابعة.',
  );

  /// Primary continue action.
  String get continueLabel => _t('Continue', 'متابعة');

  /// Emergency reason sheet title.
  String get reasonTitle => _t('Emergency 5-Minute Pass', 'تصريح طارئ 5 دقائق');

  /// Emergency reason sheet guidance.
  String get reasonSubtitle => _t(
    'Pick the honest reason — it is logged for your Sunday review.',
    'اختر السبب بصدق — يُسجَّل لمراجعة الأحد.',
  );

  /// Reason: Family.
  String get reasonFamily => _t('Family', 'العائلة');

  /// Reason: Urgent Work.
  String get reasonUrgentWork => _t('Urgent Work', 'عمل عاجل');

  /// Reason: Financial.
  String get reasonFinancial => _t('Financial', 'مالي');

  /// Reason: Boredom/Bypass.
  String get reasonBoredomBypass => _t('Boredom / Bypass', 'ملل / تجاوز');

  /// Inline validation copy when no reason is picked.
  String get reasonError =>
      _t('Choose a reason to continue.', 'اختر سببًا للمتابعة.');

  /// Confirm action for the emergency pass.
  String get unlockForFive => _t('Unlock for 5 minutes', 'افتح لمدة 5 دقائق');

  /// Shown while the native unlock is in flight.
  String get grantingLabel => _t('Unlocking…', 'جارٍ الفتح…');

  /// Granted title.
  String get grantedTitle =>
      _t('Shield cleared for 5 minutes', 'فُتح الدرع لمدة 5 دقائق');

  /// Granted body naming the logged reason.
  String grantedBody(String reasonLabel) => _t(
    'Reason logged: $reasonLabel. The shield returns automatically on expiry.',
    'السبب المسجّل: $reasonLabel. يعود الدرع تلقائيًا عند انتهاء المدة.',
  );

  /// Quiet close action.
  String get doneLabel => _t('Done', 'تم');

  /// Grant failure title.
  String get grantFailedTitle =>
      _t("Couldn't clear the shield", 'تعذّر فتح الدرع');

  /// Grant failure guidance.
  String get grantFailedMessage => _t(
    'Your shield is still protecting focus. Try again.',
    'درعك ما زال يحمي تركيزك. حاول مرة أخرى.',
  );

  /// Screen-reader label for the channel option cards.
  String channelSemanticsLabel(String title, String body) => '$title. $body';

  // --- TASK-107: Drift Interceptor Banner + prayer pause copy ---

  /// Drift banner header.
  String get driftBannerTitle => _t('Drift detected', 'تم رصد تشتت');

  /// Attribution under the Anti-Vision quote.
  String get antiVisionAttribution => _t('Your Anti-Vision', 'رؤيتك المضادة');

  /// Highlight line inside the banner.
  String driftHighlightLine(String title) =>
      _t('Highlight: $title', 'مهمة اليوم: $title');

  /// Primary banner CTA (closes the tab and resumes the Highlight).
  String get closeTabAndResume =>
      _t('Close Tab & Resume Highlight', 'أغلق التبويب واستأنف مهمة اليوم');

  /// Resume-only CTA (used by the Empty and Offline faces).
  String get resumeHighlight => _t('Resume Highlight', 'استأنف مهمة اليوم');

  /// Empty face title when no Anti-Vision narrative exists.
  String get driftEmptyTitle => _t(
    "Your Anti-Vision isn't captured yet",
    'لم تُلتقط رؤيتك المضادة بعد',
  );

  /// Empty face guidance.
  String get driftEmptyMessage => _t(
    'Add it in onboarding so drift interrupts remind you what matters.',
    'أضفها في مرحلة الإعداد لتذكّرك مقاطعات التشتت بما يهم.',
  );

  /// Offline/Cached face banner.
  String get driftOfflineBanner => _t(
    'Showing your last synced focus context.',
    'يُعرض آخر سياق تركيز تمت مزامنته.',
  );

  /// Error face title.
  String get driftErrorTitle =>
      _t("Couldn't load your focus context", 'تعذّر تحميل سياق تركيزك');

  /// Error face guidance (calm, human-readable).
  String get driftErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم حاول مرة أخرى.',
  );

  /// Retry action on the Error face.
  String get driftRetry => _t('Retry', 'إعادة المحاولة');

  /// Screen-reader label for the drift banner card.
  String driftBannerSemanticsLabel(String title) =>
      _t('$title banner', 'لافتة $title');

  /// Prayer auto-pause acknowledgement (used by tests + callers).
  String get prayerPausedLabel =>
      _t('Paused for prayer', 'متوقف مؤقتًا للصلاة');
}
