/// Feature-local bilingual copy for the Health & Habits feature (EN/AR).
///
/// Kept inside `lib/features/health_habits/` so the TASK-303B Allowed PR Scope
/// stays exact (the shared `lib/l10n/*.arb` files belong to other tasks) — the
/// same convention as `finance_strings.dart`, `focus_shield_strings.dart` and
/// `menubar_strings.dart` (Doc 01 §8-11).
library;

import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Health & Habits copy in both supported languages.
class HealthStrings {
  const HealthStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory HealthStrings.of(BuildContext context) => HealthStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ------------------------------------------------------------------ Shared

  /// Screen title.
  String get title => _t('Health & Habits', 'الصحة والعادات');

  /// Shared calm retry label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared save label.
  String get save => _t('Save', 'حفظ');

  /// Shared close label.
  String get close => _t('Close', 'إغلاق');

  /// Shared loading line.
  String get loading => _t('Loading your health…', 'جارٍ تحميل صحتك…');

  /// Offline/Cached indicator copy.
  String get offlineBanner => _t(
    'Showing saved health data — will sync when online',
    'تُعرض بيانات صحية محفوظة — ستتزامن عند الاتصال',
  );

  // ------------------------------------------------------------- Screen faces

  /// First-run empty title.
  String get screenEmptyTitle => _t(
    'Set up your health baseline',
    'جهّز خط أساس صحتك',
  );

  /// First-run empty guidance.
  String get screenEmptyMessage => _t(
    'Rate your morning energy and start one tiny habit.',
    'قيّم طاقة صباحك وابدأ عادة صغيرة واحدة.',
  );

  /// First-run empty CTA.
  String get screenEmptyCta => _t('Add habit', 'أضف عادة');

  /// Screen error title.
  String get screenErrorTitle => _t(
    "Couldn't load your health view",
    'تعذر تحميل نظرة الصحة',
  );

  /// Screen error guidance.
  String get screenErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  // ---------------------------------------------------------- Readiness card

  /// Readiness section title.
  String get readinessTitle =>
      _t('Daily Energy Readiness', 'جاهزية الطاقة اليومية');

  /// Readiness empty title.
  String get readinessEmptyTitle =>
      _t('No energy reading yet', 'لا يوجد قياس طاقة بعد');

  /// Readiness empty guidance.
  String get readinessEmptyMessage => _t(
    'Rate your morning energy to see today’s readiness.',
    'قيّم طاقة صباحك لترى جاهزية اليوم.',
  );

  /// Manual mode caption.
  String readinessManualCaption(int subjective) => _t(
    'Subjective · you rated $subjective/5',
    'ذاتي · قيّمت $subjective/5',
  );

  /// Manual mode hint.
  String get readinessManualHint => _t(
    'Connect a wearable for automatic readiness',
    'اربط جهازاً قابلاً للارتداء لجاهزية تلقائية',
  );

  /// Manual sleep hours caption.
  String manualSleepCaption(double hours) => _t(
    'Sleep ${_fmt(hours)}h',
    'النوم ${_fmt(hours)} س',
  );

  /// Calibrating badge copy (Doc 03 §3.2-6).
  String calibratingBadge(int day) => _t(
    'Calibrating Baseline (Day $day/7)',
    'معايرة خط الأساس (اليوم $day/7)',
  );

  /// Calibrating weights caption.
  String get calibratingCaption =>
      _t('Sleep 70% · check-in 30%', 'النوم 70% · التسجيل 30%');

  /// Score readout beside the ring.
  String readinessScore(int score) =>
      _t('Score $score/100', 'النتيجة $score/100');

  /// Readiness semantics label.
  String readinessSemantics(int value) => _t(
    'Energy readiness $value out of 100',
    'جاهزية الطاقة $value من 100',
  );

  /// Component label.
  String componentLabel(ReadinessComponentKind kind) => switch (kind) {
    ReadinessComponentKind.sleepDuration => _t('Sleep duration', 'مدة النوم'),
    ReadinessComponentKind.sleepArchitecture => _t(
      'Sleep architecture',
      'بنية النوم',
    ),
    ReadinessComponentKind.hrvAnomaly => _t('HRV anomaly', 'تغير معدل HRV'),
    ReadinessComponentKind.restingHeartRate => _t(
      'Resting heart rate',
      'معدل نبض الراحة',
    ),
    ReadinessComponentKind.subjectiveCalibration => _t(
      'Morning check-in',
      'تسجيل الصباح',
    ),
  };

  /// Anomaly pill label.
  String anomalyLabel(ReadinessAnomaly anomaly) => switch (anomaly) {
    ReadinessAnomaly.sleepDeprivation => _t(
      'Short sleep — rest suggested',
      'نوم قليل — يُنصح بالراحة',
    ),
    ReadinessAnomaly.rhrSpike => _t(
      'Elevated resting heart rate',
      'ارتفاع معدل نبض الراحة',
    ),
    ReadinessAnomaly.missedCriticalRegimen => _t(
      'Missed essential medication',
      'دواء أساسي لم يُؤخذ',
    ),
  };

  /// Slider label.
  String get sliderLabel =>
      _t('How is your morning energy?', 'كيف طاقة صباحك؟');

  /// Slider value readout.
  String sliderValue(int value) => _t('$value / 5', '$value / 5');

  /// Readiness error title.
  String get readinessErrorTitle =>
      _t("Couldn't load your energy readiness", 'تعذر تحميل جاهزية الطاقة');

  // ------------------------------------------------------------- Trend card

  /// Trends section title.
  String get trendsTitle => _t('Sleep & HRV trends', 'اتجاهات النوم وHRV');

  /// iOS empty title (HealthKit access not granted).
  String get trendsEmptyIosTitle =>
      _t('Allow HealthKit access', 'اسمح بالوصول إلى HealthKit');

  /// iOS empty guidance.
  String get trendsEmptyIosMessage => _t(
    'See your sleep and HRV trends from Apple Health.',
    'شاهد اتجاهات نومك وHRV من Apple Health.',
  );

  /// iOS connect CTA.
  String get trendsConnectCta => _t('Connect Health', 'اربط Health');

  /// Other-platform empty title.
  String get trendsOtherTitle => _t('Connect on iPhone', 'اربط من الآيفون');

  /// Other-platform empty guidance.
  String get trendsOtherMessage => _t(
    'HealthKit syncs your sleep and HRV on iPhone.',
    'يزامن HealthKit نومك وHRV على الآيفون.',
  );

  /// Sleep series label.
  String get sleepLabel => _t('Sleep (h)', 'النوم (س)');

  /// HRV series label.
  String get hrvLabel => _t('HRV (ms)', 'HRV (مللي ث)');

  /// Not-enough-samples caption.
  String get trendsNotEnough => _t(
    'Not enough recent samples yet.',
    'لا توجد عينات حديثة كافية بعد.',
  );

  /// Sleep semantics summary.
  String trendsSemanticsSleep(String latest, String? change) => change == null
      ? _t('Sleep latest $latest hours', 'أحدث نوم $latest ساعة')
      : _t(
          'Sleep latest $latest hours, $change percent change over the recent '
              'window',
          'أحدث نوم $latest ساعة، تغير $change بالمئة خلال الفترة '
              'الأخيرة',
        );

  /// HRV semantics summary.
  String trendsSemanticsHrv(String latest, String? change) => change == null
      ? _t('HRV latest $latest milliseconds', 'أحدث HRV $latest مللي ثانية')
      : _t(
          'HRV latest $latest milliseconds, $change percent change over the '
              'recent window',
          'أحدث HRV $latest مللي ثانية، تغير $change بالمئة خلال الفترة '
              'الأخيرة',
        );

  /// Trends error title.
  String get trendsErrorTitle =>
      _t("Couldn't load your trends", 'تعذر تحميل الاتجاهات');

  // ------------------------------------------------------------ Habits card

  /// Habits section title.
  String get habitsTitle => _t('Active building habits', 'العادات قيد البناء');

  /// Capacity indicator copy.
  String capacityLabel(int count, int max) =>
      _t('Capacity $count/$max', 'السعة $count/$max');

  /// Capacity-full guidance.
  String get capacityFullNote => _t(
    'Slots full — new habits wait in the incubator',
    'السعة ممتلئة — العادات الجديدة تنتظر في الحاضنة',
  );

  /// Habits empty title.
  String get habitsEmptyTitle =>
      _t('No building habits yet', 'لا عادات قيد البناء بعد');

  /// Habits empty guidance.
  String get habitsEmptyMessage => _t(
    'Start one tiny habit — under two minutes.',
    'ابدأ عادة صغيرة واحدة — أقل من دقيقتين.',
  );

  /// Add-habit CTA.
  String get habitsAddCta => _t('Add habit', 'أضف عادة');

  /// Maintenance rung label.
  String get maintenanceTitle => _t('Maintenance', 'صيانة');

  /// Friction-audit prompt after 2 consecutive misses (Doc 03 §3.3).
  String get missedWarning => _t(
    '2 days missed — a friction audit is suggested',
    'يومان فائتان — يُقترح مراجعة العوائق',
  );

  /// Consistency readout.
  String consistencyLabel(String pct) =>
      _t('14-day consistency $pct%', 'اتساق 14 يوماً $pct%');

  /// Next-stage caption.
  String nextStageLabel(HabitStage? stage) => stage == null
      ? _t('No next stage yet', 'لا مرحلة تالية بعد')
      : _t('Next: ${stageLabel(stage)}', 'التالي: ${stageLabel(stage)}');

  /// Ladder rung / stage label.
  String stageLabel(HabitStage stage) => switch (stage) {
    HabitStage.incubator => _t('Incubator', 'الحاضنة'),
    HabitStage.seed => _t('Seed', 'بذرة'),
    HabitStage.sprout => _t('Sprout', 'برعم'),
    HabitStage.rooted => _t('Rooted', 'متجذر'),
    HabitStage.maintenance => _t('Maintenance', 'صيانة'),
  };

  /// Ladder horizon caption (Doc 03 §3.1 median 59–66 days).
  String get ladderCaption => _t(
    'Automaticity builds over ~2 months (median 59–66 days)',
    'تتكون التلقائية خلال نحو شهرين (الوسيط 59–66 يوماً)',
  );

  /// BJ Fogg anchor sentence.
  String anchorLine(String anchor, String seedAction) => _t(
    'Immediately after $anchor, I will $seedAction',
    'مباشرة بعد $anchor، سأقوم بـ $seedAction',
  );

  /// Habit momentum semantics.
  String habitMomentumSemantics(String title, int pct) => _t(
    '$title momentum $pct percent',
    'زخم $title $pct بالمئة',
  );

  /// Check-in status label.
  String checkInLabel(HabitCheckInStatus status) => switch (status) {
    HabitCheckInStatus.done => _t('Done', 'تم'),
    HabitCheckInStatus.skipped => _t('Skipped', 'تخطي'),
    HabitCheckInStatus.grace => _t('Grace', 'عذر'),
  };

  /// Habits error title.
  String get habitsErrorTitle =>
      _t("Couldn't load your habits", 'تعذر تحميل العادات');

  // --------------------------------------------------------- Incubator card

  /// Incubator section title.
  String get incubatorTitle => _t('Habit incubator', 'حاضنة العادات');

  /// Incubator empty title.
  String get incubatorEmptyTitle =>
      _t('Your incubator queue is clear', 'قائمة الحاضنة فارغة');

  /// Incubator empty guide.
  String get incubatorEmptyMessage => _t(
    'New habits wait here when both building slots are busy.',
    'تنتظر العادات الجديدة هنا عندما تكون سعتا البناء مشغولتين.',
  );

  /// Unlock criteria caption.
  String unlockLabel(int pct) =>
      _t('Unlocks at $pct% stability', 'تُفتح عند ثبات $pct%');

  /// Activate CTA.
  String get activateCta => _t('Activate', 'تفعيل');

  /// Refusal caption when no slot is free.
  String get activateRefused => _t(
    'Still waiting — a building slot is busy.',
    'لا يزال في الانتظار — إحدى سعات البناء مشغولة.',
  );

  /// Incubator error title.
  String get incubatorErrorTitle =>
      _t("Couldn't load the incubator", 'تعذر تحميل الحاضنة');

  // -------------------------------------------------------- Conditions card

  /// Conditions section title.
  String get conditionsTitle => _t(
    'Medical conditions & safety constraints',
    'الحالات الطبية وقيود السلامة',
  );

  /// Conditions error title.
  String get conditionsErrorTitle =>
      _t("Couldn't load your conditions", 'تعذر تحميل الحالات');

  /// Conditions empty title.
  String get conditionsEmptyTitle =>
      _t('No conditions on file', 'لا توجد حالات مسجلة');

  /// Conditions empty guidance.
  String get conditionsEmptyMessage => _t(
    'Add a condition to shape safer recommendations.',
    'أضف حالة لتوجيه توصيات أكثر أماناً.',
  );

  /// Add-condition CTA.
  String get conditionsAddCta => _t('Add condition', 'أضف حالة');

  /// Contraindications title.
  String get contraindicationsTitle =>
      _t('Active safety rules today', 'قواعد السلامة النشطة اليوم');

  /// Contraindications error title.
  String get contraindicationsErrorTitle =>
      _t("Couldn't load safety rules", 'تعذر تحميل قواعد السلامة');

  /// Contraindications empty copy.
  String get contraindicationsEmpty =>
      _t('No safety rules apply today.', 'لا قواعد سلامة تنطبق اليوم.');

  /// Active condition chip.
  String get conditionActiveLabel => _t('Active', 'نشطة');

  /// Paused condition chip.
  String get conditionPausedLabel => _t('Paused', 'متوقفة');

  /// Constraints field label.
  String get constraintsLabel => _t('Safety constraints', 'قيود السلامة');

  /// Known constraint key label.
  String constraintLabel(String key) => switch (key) {
    'no_high_impact_running' => _t(
      'No high-impact running',
      'لا جري عالي التأثير',
    ),
    _ => key.replaceAll('_', ' '),
  };

  /// Edit CTA.
  String get editCta => _t('Edit', 'تعديل');

  /// Delete CTA.
  String get deleteCta => _t('Delete', 'حذف');

  /// Delete confirmation title.
  String get deleteConfirmTitle =>
      _t('Delete this condition?', 'حذف هذه الحالة؟');

  /// Delete confirmation body.
  String get deleteConfirmBody => _t(
    'Its safety constraints stop applying immediately.',
    'تتوقف قيود السلامة الخاصة بها فوراً.',
  );

  /// Editor sheet title (new).
  String get conditionEditorTitleNew => _t('Add condition', 'إضافة حالة');

  /// Editor sheet title (edit).
  String get conditionEditorTitleEdit => _t('Edit condition', 'تعديل الحالة');

  /// Condition name label.
  String get conditionNameLabel => _t('Condition', 'الحالة');

  /// Category label.
  String get categoryLabel => _t('Category', 'الفئة');

  /// Severity label.
  String get severityLabel => _t('Severity', 'الشدة');

  /// Condition name validation error.
  String get conditionNameError =>
      _t('Enter a condition name', 'أدخل اسم الحالة');

  /// Custom rule key label.
  String get customRuleLabel => _t('Custom rule key', 'مفتاح قاعدة مخصص');

  /// Save condition CTA.
  String get saveCondition => _t('Save condition', 'حفظ الحالة');

  /// Condition save error.
  String get conditionSaveError => _t(
    'Could not save the condition. Try again.',
    'تعذر حفظ الحالة. أعد المحاولة.',
  );

  /// Category label for wire values.
  String categoryOptionLabel(String wire) => switch (wire) {
    'chronic' => _t('Chronic', 'مزمنة'),
    'temporary' => _t('Temporary', 'مؤقتة'),
    'latent' => _t('Latent', 'كامنة'),
    _ => wire,
  };

  /// Mandatory non-diagnostic wellness disclaimer (Doc 06 §5.3-4).
  String get disclaimer => _t(
    'Educational tracking only — not medical advice. Always confirm condition '
        'or medication changes with your doctor or pharmacist.',
    'تتبع تعليمي فقط — وليس نصيحة طبية. راجع دائماً طبيبك أو صيدليك قبل أي '
        'تغيير في الحالة أو الدواء.',
  );

  // ---------------------------------------------------------- Wearable card

  /// Wearable section title.
  String get wearableTitle => _t(
    'Connected wearable & DIY webhook',
    'الجهاز القابل للارتداء وخطاف DIY',
  );

  /// Connected state.
  String get wearableConnected =>
      _t('Connected via Apple Health', 'متصل عبر Apple Health');

  /// Needs-permission state.
  String get wearableNeedsPermission =>
      _t('HealthKit access needed', 'الوصول إلى HealthKit مطلوب');

  /// Connect CTA.
  String get wearableConnectCta =>
      _t('Connect Apple Health', 'اربط Apple Health');

  /// Other-platform title.
  String get wearableOtherTitle => _t('Connect on iPhone', 'اربط من الآيفون');

  /// Other-platform message.
  String get wearableOtherMessage => _t(
    'HealthKit syncs on iPhone. Send DIY webhook data from any device.',
    'يزامن HealthKit على الآيفون. أرسل بيانات خطاف DIY من أي جهاز.',
  );

  /// DIY webhook endpoint label.
  String get wearableIngestTitle =>
      _t('DIY webhook endpoint', 'نقطة نهاية خطاف DIY');

  /// DIY webhook route.
  String get wearableIngestEndpoint =>
      'POST /api/v1/integrations/biometrics/ingest';

  /// DIY webhook header hint.
  String get wearableIngestHint => _t(
    'Send your bearer token, X-Device-Id and Idempotency-Key headers.',
    'أرسل ترويسات رمز الحامل وX-Device-Id وIdempotency-Key.',
  );

  /// Wearable error title.
  String get wearableErrorTitle =>
      _t("Couldn't read wearable status", 'تعذر قراءة حالة الجهاز');

  /// Wearable source line.
  String wearableSource(String source) => _t(
    'Sample source: $source',
    'مصدر العينة: $source',
  );

  // -------------------------------------------------------- Add habit sheet

  /// Add habit sheet title.
  String get addHabitTitle => _t('New building habit', 'عادة بناء جديدة');

  /// Habit name label.
  String get habitNameLabel => _t('Habit name', 'اسم العادة');

  /// Anchor field label.
  String get anchorLabel => _t('Anchor event', 'الحدث المرساة');

  /// Anchor hint.
  String get anchorHint => _t('e.g. Fajr', 'مثل الفجر');

  /// Seed action label.
  String get seedActionLabel =>
      _t('Seed action (under 2 min)', 'فعل البذرة (أقل من دقيقتين)');

  /// Target action label.
  String get targetActionLabel => _t('Target action', 'الفعل الهدف');

  /// Habit name validation error.
  String get habitNameError => _t('Enter a habit name', 'أدخل اسم العادة');

  /// Anchor validation error.
  String get anchorError => _t('Describe the anchor event', 'صف الحدث المرساة');

  /// Seed action validation error.
  String get seedError => _t('Describe the seed action', 'صف فعل البذرة');

  /// Target action validation error.
  String get targetError => _t('Describe the target action', 'صف الفعل الهدف');

  /// Save habit CTA.
  String get saveHabit => _t('Save habit', 'حفظ العادة');

  /// Incubator routing notice.
  String get incubatorNotice => _t(
    'When both slots are full, new habits wait in the incubator.',
    'عند امتلاء السعتين تنتظر العادات الجديدة في الحاضنة.',
  );

  /// Pillar field label.
  String get pillarLabel => _t('Life pillar', 'ركيزة الحياة');

  /// Pillar list unavailable error.
  String get pillarUnavailable => _t(
    'Could not load your life pillars. Check your connection.',
    'تعذر تحميل ركائز حياتك. تحقق من اتصالك.',
  );

  /// Save habit failure copy.
  String get habitSaveError => _t(
    'Could not save the habit. Try again.',
    'تعذر حفظ العادة. أعد المحاولة.',
  );

  /// Pillar label for known keys.
  String pillarOptionLabel(String key) => switch (key) {
    'health' => _t('Health', 'الصحة'),
    'spiritual' => _t('Spiritual', 'الروحاني'),
    'family' => _t('Family', 'العائلة'),
    'career' => _t('Business', 'العمل'),
    'knowledge' => _t('Knowledge', 'المعرفة'),
    'finance' => _t('Finance', 'المال'),
    _ => key,
  };

  String _fmt(double value) {
    final rounded = (value * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toStringAsFixed(1);
  }
}
