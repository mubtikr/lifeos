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
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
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

  // ------------------------------------------- Regimen & Labs (TASK-304B)

  /// Deep view section switch: overview tab.
  String get sectionOverview => _t('Overview', 'نظرة عامة');

  /// Deep view section switch: Regimen & Labs tab.
  String get sectionRegimenLabs => _t('Regimen & Labs', 'الجدول والمختبرات');

  /// Today Home Card 4 regimen section title.
  String get regimenCardTitle => _t('Today’s regimen', 'جدول اليوم');

  /// Take All in Slot CTA.
  String get takeAllInSlot => _t('Take all', 'خذ الكل');

  /// Slot group label for the wire/group key.
  String slotGroupLabel(SlotGroupKey key) => switch (key) {
    SlotGroupKey.morningFasted => _t('Morning Fasted', 'صباحاً فارغ'),
    SlotGroupKey.withLunch => _t('With Lunch', 'مع الغداء'),
    SlotGroupKey.beforeSleep => _t('Before Sleep', 'قبل النوم'),
    SlotGroupKey.fixedTime => _t('Fixed time', 'وقت محدد'),
    SlotGroupKey.unscheduled => _t('Unscheduled', 'غير مجدول'),
  };

  /// Dose status chip label.
  String doseStatusLabel(DoseStatus status) => switch (status) {
    DoseStatus.taken => _t('Taken', 'أُخذ'),
    DoseStatus.late => _t('Taken · late', 'أُخذ · متأخر'),
    DoseStatus.skipped => _t('Skipped', 'تم التخطي'),
    DoseStatus.missed => _t('Missed', 'فائت'),
    DoseStatus.pending => _t('Not taken', 'لم يُؤخذ'),
  };

  /// Taken timestamp caption (`Taken · 07:05`).
  String doseTakenAt(String clock) => _t('Taken · $clock', 'أُخذ · $clock');

  /// Slot pill semantics label.
  String doseSemantics(String name, String statusLabel) =>
      _t('$name, $statusLabel', '$name، $statusLabel');

  /// Take All in Slot semantics label.
  String takeAllSemantics(String groupLabel) =>
      _t('Take all in $groupLabel', 'خذ الكل في $groupLabel');

  /// Active regimen editor title (new).
  String get addRegimenTitle => _t('Add regimen', 'إضافة دواء');

  /// Active regimen editor title (edit).
  String get editRegimenTitle => _t('Edit regimen', 'تعديل الدواء');

  /// Fasted buffer countdown pill (Doc 07 §6.7-60 wording family).
  String fastedBufferPill(int minutes) => _t(
    'Fasted window · Coffee/meal safe in ${minutes}m',
    'نافذة صيام · القهوة/الطعام آمن بعد $minutes د',
  );

  /// Fasted buffer pill semantics label.
  String fastedBufferSemantics(String name, int minutes) => _t(
    'Fasted window after $name. Coffee or meal safe in $minutes minutes.',
    'نافذة صيام بعد $name. القهوة أو الطعام آمن بعد $minutes دقيقة.',
  );

  /// Regimen & Labs section title.
  String get regimenTabTitle => _t('Regimen & Labs', 'الجدول والمختبرات');

  /// Regimen section loading line.
  String get regimenLoading =>
      _t('Loading your regimen…', 'جارٍ تحميل الجدول…');

  /// Regimen section empty title.
  String get regimenEmptyTitle =>
      _t('Add your first medication or supplement', 'أضف أول دواء أو مكمّل');

  /// Regimen section empty guidance.
  String get regimenEmptyMessage => _t(
    'Build your daily stack and we’ll keep absorption spacing calm and safe.',
    'أنشئ جدولك اليومي وسنحافظ على فواصل الامتصاص بهدوء وأمان.',
  );

  /// Regimen section empty CTA.
  String get regimenEmptyCta => _t('Add regimen', 'أضف دواءً');

  /// Regimen section error title.
  String get regimenErrorTitle =>
      _t('Couldn’t load your regimen', 'تعذر تحميل الجدول');

  /// Regimen section generic guidance/error message.
  String get regimenErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Mandatory non-diagnostic regimen disclaimer (Doc 07 §6.7-61,
  /// Doc 03 §3.4-8).
  String get regimenDisclaimer => _t(
    'Educational tracking & standard spacing checks only — always confirm '
        'medication or supplement changes with your doctor or pharmacist.',
    'تتبع تعليمي وفحوصات تباعد قياسية فقط — راجع دائماً طبيبك أو صيدليك قبل '
        'أي تغيير في الدواء أو المكمّل.',
  );

  /// Daily stack card title (sub-tab).
  String get regimenStackCardTitle => _t('My daily stack', 'جدولي اليومي');

  /// Add/quiet action for a new regimen.
  String get regimenAddCta => _t('Add', 'إضافة');

  /// 24-hour spacing timeline card title.
  String get spacingTimelineTitle =>
      _t('24-hour safe spacing', 'تباعد آمن على 24 ساعة');

  /// Spacing timeline semantics summary.
  String spacingTimelineSemantics(int conflicts) => conflicts == 0
      ? _t(
          '24-hour spacing timeline with no conflicts.',
          'خط زمني للتباعد على 24 ساعة بدون تعارضات.',
        )
      : _t(
          '24-hour spacing timeline with $conflicts conflicts.',
          'خط زمني للتباعد على 24 ساعة مع $conflicts تعارضات.',
        );

  /// Timeline safe-window segment label.
  String spacingWindowLabel(String name, String clock) =>
      _t('$name · $clock', '$name · $clock');

  /// Timeline conflict marker label.
  String spacingConflictMarker(String a, String b) =>
      _t('$a ↔ $b · conflict', '$a ↔ $b · تعارض');

  /// Late-dose ripple shift note (fixture #35).
  String rippleShiftLine(String name, String clock) => _t(
    '$name shifted to $clock · auto-spaced',
    'تم تأجيل $name إلى $clock · تباعد تلقائي',
  );

  /// Conflict alert card title.
  String get conflictCardTitle =>
      _t('Spacing conflict alerts', 'تنبيهات تعارض التباعد');

  /// Conflict card error title.
  String get conflictErrorTitle =>
      _t('Couldn’t load spacing conflicts', 'تعذر تحميل تعارضات التباعد');

  /// Quiet no-conflict line.
  String get noConflictsTitle =>
      _t('No spacing conflicts today', 'لا تعارضات في التباعد اليوم');

  /// Quiet no-conflict guidance.
  String get noConflictsMessage => _t(
    'Safe buffers are respected between every item.',
    'الفجوات الآمنة محفوظة بين كل العناصر.',
  );

  /// Conflict headline naming both items.
  String conflictHeadline(String fastedName, String conflictingName) => _t(
    '$fastedName ↔ $conflictingName',
    '$fastedName ↔ $conflictingName',
  );

  /// Severity chip for a conflict.
  String conflictSeverity(bool critical) => critical
      ? _t('Prescription-critical conflict', 'تعارض مع دواء حرج')
      : _t('Absorption conflict', 'تعارض امتصاص');

  /// Required gap line.
  String requiredGapLabel(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    final gap = rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
    return _t('Needs ≥ $gap apart', 'يفصل بينهما ≥ $gap');
  }

  /// Safe-from proposal line.
  String safeFromLabel(String clock) => _t('Safe from $clock', 'آمن من $clock');

  /// Proposal arrow line (`Name → anchor · 14:30`).
  String proposalLine(String name, String target, String? clock) =>
      clock == null
      ? _t('$name → $target', '$name → $target')
      : _t('$name → $target · $clock', '$name → $target · $clock');

  /// One-tap Auto-Space Safely CTA (Doc 07 §6.7-61).
  String get autoSpaceCta => _t('Auto-Space Safely', 'تباعد آمن تلقائياً');

  /// Safe-stack proposals heading.
  String get proposalsHeading =>
      _t('Proposed safe stack', 'الترتيب الآمن المقترح');

  /// Anchor label for a timing-anchor wire value.
  String timingAnchorOptionLabel(String wire) => switch (wire) {
    'upon_waking_fasted' => _t('Upon waking (fasted)', 'عند الاستيقاظ (فارغ)'),
    'after_fajr' => _t('After Fajr', 'بعد الفجر'),
    'with_breakfast' => _t('With breakfast', 'مع الفطور'),
    'with_main_meal' => _t('With main meal', 'مع الوجبة الرئيسية'),
    'after_maghrib' => _t('After Maghrib', 'بعد المغرب'),
    'before_sleep' => _t('Before sleep', 'قبل النوم'),
    'fixed_time' => _t('Fixed time', 'وقت محدد'),
    _ => wire.replaceAll('_', ' '),
  };

  /// Food-rule label for a wire value.
  String foodRuleOptionLabel(String wire) => switch (wire) {
    'empty_stomach' => _t('Empty stomach', 'على معدة فارغة'),
    'with_meal' => _t('With meal', 'مع الأكل'),
    'with_fatty_meal' => _t('With a fatty meal', 'مع وجبة دسمة'),
    'any' => _t('Any', 'أي وقت'),
    _ => wire.replaceAll('_', ' '),
  };

  /// Urgency-tier label for a wire value.
  String regimenTypeOptionLabel(String wire) => switch (wire) {
    'prescription_critical' => _t('Prescription critical', 'دواء حرج'),
    'daily_supplement' => _t('Daily supplement', 'مكمل يومي'),
    'temporary_course' => _t('Temporary course', 'كورس مؤقت'),
    'as_needed_prn' => _t('As needed', 'عند الحاجة'),
    _ => wire.replaceAll('_', ' '),
  };

  // ---------------------------------------------------- Stock & Refill

  /// Stock card title.
  String get stockTitle => _t('Stock & refill', 'المخزون وإعادة التعبئة');

  /// Stock card error title.
  String get stockErrorTitle =>
      _t('Couldn’t load your stock', 'تعذر تحميل المخزون');

  /// Stock empty line.
  String get stockEmptyTitle =>
      _t('No stock tracked yet', 'لا مخزون متتبع بعد');

  /// Stock empty line guidance.
  String get stockEmptyMessage => _t(
    'Add pill counts when creating a regimen to see refill reminders.',
    'أضف عدد الأقراص عند إنشاء الدواء لرؤية تذكيرات إعادة التعبئة.',
  );

  /// Pills left count.
  String stockCount(int pills) => _t('$pills pills left', 'بقي $pills قرص');

  /// Estimated days left.
  String stockDaysLeft(int days) => _t('~$days days left', 'نحو $days يوماً');

  /// Refill due pill label.
  String get refillDuePill => _t('Refill due', 'إعادة التعبئة مستحقة');

  /// Restock CTA label.
  String restockCta(int pills) =>
      _t('Restock (+$pills)', 'أعد التعبئة (+$pills)');

  /// Estimated pack cost caption (exact decimal string, no math).
  String stockCostLabel(String egp) => _t('Est. EGP $egp', 'التقدير $egp ج.م');

  // ---------------------------------------------------- Lab panels

  /// Labs card title.
  String get labsTitle =>
      _t('Lab panels & Doctor Summary', 'المختبرات وملخص الطبيب');

  /// Labs error title.
  String get labsErrorTitle =>
      _t('Couldn’t load your lab results', 'تعذر تحميل نتائج المختبر');

  /// Labs empty title.
  String get labsEmptyTitle => _t('No lab results yet', 'لا نتائج مختبر بعد');

  /// Labs empty guidance.
  String get labsEmptyMessage => _t(
    'Log a panel to track biomarkers against their reference ranges.',
    'سجّل فحصاً لتتبع المؤشرات مقابل نطاقاتها المرجعية.',
  );

  /// Add lab result CTA.
  String get labsAddCta => _t('Add lab result', 'أضف نتيجة مختبر');

  /// In-range chip.
  String get labInRange => _t('Within range', 'داخل النطاق');

  /// Out-of-range chip.
  String get labOutOfRange => _t('Outside range', 'خارج النطاق');

  /// Reference band caption.
  String labReferenceRange(String range) =>
      _t('Reference $range', 'المرجع $range');

  /// Delta line (`-0.9 vs previous`).
  String labDelta(String delta) => _t('$delta vs previous', '$delta عن السابق');

  /// Next-due caption.
  String labNextDue(String date) =>
      _t('Next test due $date', 'الفحص القادم $date');

  /// Trend semantics summary.
  String labTrendSemantics(
    String name,
    String value,
    String unit,
    String rangeState,
  ) => _t(
    '$name $value $unit, $rangeState',
    '$name $value $unit، $rangeState',
  );

  // ---------------------------------------------------- Doctor Summary

  /// Export Doctor Summary CTA.
  String get doctorSummaryCta =>
      _t('Export Doctor Summary', 'تصدير ملخص الطبيب');

  /// Doctor Summary sheet title.
  String get doctorSummaryTitle => _t('Doctor Summary', 'ملخص الطبيب');

  /// Summary loading line.
  String get doctorSummaryLoading =>
      _t('Preparing your summary…', 'جارٍ تجهيز الملخص…');

  /// Summary error title.
  String get doctorSummaryErrorTitle =>
      _t('Couldn’t load the summary', 'تعذر تحميل الملخص');

  /// Copy summary CTA.
  String get doctorSummaryCopy => _t('Copy summary', 'انسخ الملخص');

  /// Copied confirmation.
  String get doctorSummaryCopied => _t('Copied', 'تم النسخ');

  // ---------------------------------------------------- Add/edit sheets

  /// Regimen name field label.
  String get regimenNameLabel => _t('Name', 'الاسم');

  /// Regimen name validation error.
  String get regimenNameError => _t('Enter a name', 'أدخل الاسم');

  /// Regimen type field label.
  String get regimenTypeFieldLabel => _t('Type', 'النوع');

  /// Ingredients field label.
  String get ingredientsLabel => _t('Active ingredients', 'المكونات الفعالة');

  /// Ingredients hint.
  String get ingredientsHint => _t(
    'e.g. levothyroxine, calcium, magnesium',
    'مثل: levothyroxine, calcium',
  );

  /// Dose amount field label.
  String get dosageAmountLabel => _t('Dose amount', 'مقدار الجرعة');

  /// Dose unit field label.
  String get dosageUnitLabel => _t('Dose unit', 'وحدة الجرعة');

  /// Timing anchor field label.
  String get timingAnchorFieldLabel => _t('Timing', 'التوقيت');

  /// Food rule field label.
  String get foodRuleFieldLabel => _t('Food rule', 'قاعدة الطعام');

  /// Fasted buffer field label.
  String get fastedBufferLabel =>
      _t('Fasted buffer (minutes)', 'فاصل الصيام (دقائق)');

  /// Pills remaining field label.
  String get pillsRemainingLabel => _t('Pills remaining', 'الأقراص المتبقية');

  /// Pack size field label.
  String get packSizeLabel => _t('Pack size', 'حجم العلبة');

  /// Refill threshold field label.
  String get refillThresholdLabel =>
      _t('Refill threshold (days)', 'حد إعادة التعبئة (أيام)');

  /// Pack cost field label.
  String get packCostLabel => _t('Estimated pack cost', 'تكلفة تقديرية للعلبة');

  /// Save regimen CTA.
  String get saveRegimen => _t('Save regimen', 'حفظ الدواء');

  /// Regimen save failure copy.
  String get regimenSaveError => _t(
    'Could not save the regimen. Try again.',
    'تعذر حفظ الدواء. أعد المحاولة.',
  );

  /// Add lab result sheet title.
  String get addLabTitle => _t('Add lab result', 'إضافة نتيجة مختبر');

  /// Biomarker field label.
  String get biomarkerLabel => _t('Biomarker', 'المؤشر');

  /// Biomarker hint.
  String get biomarkerHint => _t('e.g. tsh, vitamin_d', 'مثل: tsh, vitamin_d');

  /// Biomarker validation error.
  String get biomarkerError => _t('Enter a biomarker', 'أدخل المؤشر');

  /// Panel name field label.
  String get panelNameLabel => _t('Panel (optional)', 'الفحص (اختياري)');

  /// Lab value field label.
  String get labValueLabel => _t('Value', 'القيمة');

  /// Lab value validation error.
  String get labValueError => _t('Enter a number', 'أدخل رقماً');

  /// Lab unit field label.
  String get labUnitLabel => _t('Unit', 'الوحدة');

  /// Reference low field label.
  String get refLowLabel => _t('Reference low', 'الحد الأدنى');

  /// Reference high field label.
  String get refHighLabel => _t('Reference high', 'الحد الأعلى');

  /// Tested date field label.
  String get testedAtLabel =>
      _t('Tested date (YYYY-MM-DD)', 'تاريخ الفحص (YYYY-MM-DD)');

  /// Next due field label.
  String get nextDueLabel =>
      _t('Next due (YYYY-MM-DD)', 'الفحص القادم (YYYY-MM-DD)');

  /// Save lab result CTA.
  String get saveLab => _t('Save lab result', 'حفظ نتيجة المختبر');

  /// Lab save failure copy.
  String get labSaveError => _t(
    'Could not save the lab result. Try again.',
    'تعذر حفظ نتيجة المختبر. أعد المحاولة.',
  );

  String _fmt(double value) {
    final rounded = (value * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toStringAsFixed(1);
  }
}
