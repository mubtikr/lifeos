/// Feature-local bilingual copy for the Health & Habits feature (EN/AR).
///
/// Kept inside `lib/features/health_habits/` so the TASK-303B Allowed PR Scope
/// stays exact (the shared `lib/l10n/*.arb` files belong to other tasks) — the
/// same convention as `finance_strings.dart`, `focus_shield_strings.dart` and
/// `menubar_strings.dart` (Doc 01 §8-11). T-P6-06 applies the Chapter 3 §7.2
/// Arabic fix table (plurals, units, bidi, active voice) directly here.
library;

import 'package:lifeos_app/features/health_habits/domain/habit_check_in.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_models.dart';
import 'package:lifeos_app/features/health_habits/domain/habit_stage.dart';
import 'package:lifeos_app/features/health_habits/domain/readiness_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart'
    show biomarkerLabel, formatClock;
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Health & Habits copy in both supported languages.
class HealthStrings {
  const HealthStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory HealthStrings.of(BuildContext context) => HealthStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Direct construction for pure copy tests.
  const HealthStrings.forLanguage({required this.isArabic});

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // -------------------------------------------------------- Arabic plural

  /// Arabic counted noun: 0/1/2/3–10/11+ forms.
  String _arCount(int count, List<String> forms) {
    final n = count.abs();
    if (n == 0) return '${forms[2]} $count';
    if (n == 1) return forms[0];
    if (n == 2) return forms[1];
    if (n >= 3 && n <= 10) return '$count ${forms[2]}';
    return '$count ${forms[3]}';
  }

  String _enCount(int count, String singular, String plural) =>
      count == 1 ? '1 $singular' : '$count $plural';

  // ------------------------------------------------------------------ Shared

  /// Screen title.
  String get title => _t('Health & Habits', 'الصحة والعادات');

  /// Shared calm retry label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared save label.
  String get save => _t('Save', 'احفظ');

  /// Shared close label.
  String get close => _t('Close', 'إغلاق');

  /// Shared loading line.
  String get loading =>
      _t('Loading your health…', 'جارٍ تحميل بياناتك الصحية…');

  /// Offline/Cached indicator copy.
  String get offlineBanner => _t(
    'Showing your saved health data — it will update automatically when '
        'you’re back online.',
    'تعرض الآن بياناتك الصحية المحفوظة، وستُحدَّث تلقائياً عند عودة الاتصال.',
  );

  /// Generic connection failure line used for snackbars.
  String get connectionErrorSnack => _t(
    'Couldn’t complete — check your connection',
    'تعذر — تحقق من اتصالك',
  );

  /// Undo action label.
  String get undoLabel => _t('Undo', 'تراجع');

  /// Expand more toggle.
  String get moreToggle => _t('More', 'المزيد');

  /// Collapse toggle.
  String get lessToggle => _t('Show less', 'أقل');

  /// Quiet copy label.
  String get copyCta => _t('Copy', 'انسخ');

  // ------------------------------------------------------------- Screen faces

  /// First-run empty title.
  String get screenEmptyTitle => _t(
    'Start with your health baseline',
    'ابدأ بقياس أساسك الصحي',
  );

  /// First-run empty guidance.
  String get screenEmptyMessage => _t(
    'Rate your morning energy and start one tiny habit — under two minutes.',
    'سجّل طاقة صباحك وابدأ عادة صغيرة — لا تتجاوز دقيقتين.',
  );

  /// First-run empty CTA.
  String get screenEmptyCta => _t('Add habit', 'أضف عادة');

  /// Screen error title.
  String get screenErrorTitle => _t(
    'Couldn’t load your health data',
    'تعذر تحميل بيانات الصحة',
  );

  /// Screen error guidance.
  String get screenErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  // -------------------------------------------------- Today's Health Strip

  /// Daily strip title.
  String get todayStripTitle => _t('Today’s health', 'صحة اليوم');

  /// Rate-energy CTA on the strip.
  String get rateEnergyCta => _t('Rate your morning energy', 'قيّم طاقة صباحك');

  /// Doses progress summary.
  String stripDosesProgress(int taken, int total) => _t(
    '$taken of $total doses taken',
    'أخذت $taken من $total جرعات',
  );

  /// Next dose preview line.
  String stripNextDose(String name, String clock) => _t(
    'Next dose: $name · $clock',
    'الجرعة القادمة: $name · $clock',
  );

  /// All doses done line.
  String get stripAllDosesDone =>
      _t('All of today’s doses are done', 'أخذت كل جرعات اليوم');

  /// Habits progress summary.
  String stripHabitsProgress(int done, int total) => _t(
    '$done of $total habits done',
    'أنجزت $done من $total عادات',
  );

  /// No active habits line.
  String get stripHabitsNone =>
      _t('No habits in progress yet', 'لا عادات نشطة اليوم');

  /// Active safety alert title.
  String get safetyAlertTitle => _t('Active safety alert', 'تنبيه سلامة نشط');

  /// Active safety alert CTA.
  String get safetyAlertCta => _t('Review safety', 'راجع السلامة');

  /// Compact safety rules row.
  String safetyRulesRow(int count) => _t(
    'Safety rules ($count)',
    'قواعد السلامة ($count)',
  );

  /// Compact safety rules empty line.
  String get safetyRulesEmpty =>
      _t('No active safety rules', 'لا قواعد سلامة نشطة');

  /// Safety section title.
  String get safetySectionTitle =>
      _t('Safety & conditions', 'السلامة والحالات');

  // ---------------------------------------------------------- Readiness card

  /// Readiness section title.
  String get readinessTitle =>
      _t('Today’s energy readiness', 'جاهزية الطاقة اليوم');

  /// Readiness empty title.
  String get readinessEmptyTitle =>
      _t('You haven’t rated your energy yet', 'لم تسجّل طاقتك بعد');

  /// Readiness empty guidance.
  String get readinessEmptyMessage => _t(
    'Rate your morning energy to see today’s readiness.',
    'سجّل طاقة صباحك لترى جاهزية اليوم.',
  );

  /// Manual mode caption.
  String readinessManualCaption(int subjective) => _t(
    'Your self-rating · $subjective of 5',
    'تقييمك الذاتي · $subjective من 5',
  );

  /// Manual mode hint.
  String get readinessManualHint => _t(
    'Connect a watch, ring or strap to compute readiness automatically',
    'اربط ساعة أو خاتماً ذكياً أو سماعة لحساب الجاهزية تلقائياً',
  );

  /// Manual sleep hours caption.
  String manualSleepCaption(double hours) => _t(
    'You slept ${_fmt(hours)} hours',
    'نومك ${_fmt(hours)} ساعة',
  );

  /// Optional sleep-hours field label.
  String get sleepHoursFieldLabel =>
      _t('Sleep hours (optional)', 'ساعات النوم (اختياري)');

  /// Sleep-hours hint.
  String get sleepHoursHint => _t('e.g. 7.5', 'مثل 7.5');

  /// Sleep-hours validation error.
  String get sleepHoursError => _t(
    'Enter sleep hours between 0 and 24',
    'أدخل ساعات النوم بين 0 و24',
  );

  /// Save energy rating CTA.
  String get saveEnergyCta => _t('Save rating', 'احفظ التقييم');

  /// Energy saved snackbar.
  String get energySavedSnack =>
      _t('Your energy rating was saved ✓', 'حُفظ تقييم طاقتك ✓');

  /// Energy save error snackbar.
  String get energySaveError => _t(
    'Couldn’t save your rating — try again',
    'تعذر حفظ التقييم — أعد المحاولة',
  );

  /// Calibrating badge copy (Doc 03 §3.2-6).
  String calibratingBadge(int day) => _t(
    'Calibrating your baseline (day $day of 7)',
    'نُعاير أساسك الصحي (اليوم $day من 7)',
  );

  /// Calibrating weights caption.
  String get calibratingCaption => _t(
    'Sleep weight 70% · morning check-in weight 30%',
    'وزن النوم 70% · وزن تقييمك الصباحي 30%',
  );

  /// Score readout beside the ring.
  String readinessScore(int score) =>
      _t('Today’s readiness $score of 100', 'جاهزية اليوم $score من 100');

  /// Readiness semantics label.
  String readinessSemantics(int value) => _t(
    'Energy readiness $value out of 100',
    'جاهزية الطاقة $value من 100',
  );

  /// Component label.
  String componentLabel(ReadinessComponentKind kind) => switch (kind) {
    ReadinessComponentKind.sleepDuration => _t(
      'Sleep duration',
      'مدة النوم',
    ),
    ReadinessComponentKind.sleepArchitecture => _t(
      'Sleep quality & timing',
      'جودة النوم وتوقيته',
    ),
    ReadinessComponentKind.hrvAnomaly => _t(
      'Heart-rate variability (HRV)',
      'تغيّر معدل ضربات القلب (HRV)',
    ),
    ReadinessComponentKind.restingHeartRate => _t(
      'Resting heart rate',
      'نبضك أثناء الراحة',
    ),
    ReadinessComponentKind.subjectiveCalibration => _t(
      'Morning self-rating',
      'تقييمك الصباحي',
    ),
  };

  /// Component score line (`Sleep duration · 82/100`).
  String componentScoreLine(ReadinessComponentKind kind, int score) => _t(
    '${componentLabel(kind)} · $score/100',
    '${componentLabel(kind)} · $score من 100',
  );

  /// Component contribution line.
  String componentContribution(int contributionPct) => _t(
    'Contribution $contributionPct%',
    'المساهمة $contributionPct%',
  );

  /// Anomaly pill label.
  String anomalyLabel(ReadinessAnomaly anomaly) => switch (anomaly) {
    ReadinessAnomaly.sleepDeprivation => _t(
      'You slept little — take some rest',
      'نمت قليلاً — خذ قسطاً من الراحة',
    ),
    ReadinessAnomaly.rhrSpike => _t(
      'Your resting heart rate is higher than usual',
      'نبض راحتك أعلى من المعتاد',
    ),
    ReadinessAnomaly.missedCriticalRegimen => _t(
      'You missed an essential medication',
      'لم تأخذ دواءً أساسياً',
    ),
  };

  /// Slider label.
  String get sliderLabel =>
      _t('How is your morning energy?', 'كيف طاقة صباحك؟');

  /// Slider value readout.
  String sliderValue(int value) => _t('$value of 5', '$value من 5');

  /// Readiness error title.
  String get readinessErrorTitle =>
      _t('Couldn’t load your energy readiness', 'تعذر تحميل جاهزية الطاقة');

  /// Readiness date caption.
  String readinessForDate(String date) =>
      _t('Readiness for $date', 'جاهزية $date');

  // ------------------------------------------------------------- Trend card

  /// Trends section title.
  String get trendsTitle => _t(
    'Sleep & heart-rate variability (HRV) trends',
    'اتجاهات النوم وتغيّر نبض القلب (HRV)',
  );

  /// iOS empty title (HealthKit access not granted).
  String get trendsEmptyIosTitle =>
      _t('Allow access to Apple Health', 'اسمح بالوصول إلى Apple Health');

  /// iOS empty guidance.
  String get trendsEmptyIosMessage => _t(
    'View your sleep and HRV trends from Apple Health.',
    'اعرض اتجاهات نومك وتغيّر نبض القلب من Apple Health.',
  );

  /// iOS connect CTA.
  String get trendsConnectCta =>
      _t('Connect Apple Health', 'اربط Apple Health');

  /// Other-platform empty title.
  String get trendsOtherTitle => _t('Available on iPhone', 'متاح على الآيفون');

  /// Other-platform empty guidance.
  String get trendsOtherMessage => _t(
    'Sleep and HRV data sync on iPhone via Apple Health.',
    'تتزامن بيانات النوم ونبض القلب على الآيفون عبر Apple Health.',
  );

  /// Quiet inline note on non-iOS platforms.
  String get trendsOtherInline => _t(
    'Sleep and HRV data sync on iPhone via Apple Health.',
    'تتزامن بيانات النوم ونبض القلب على الآيفون عبر Apple Health.',
  );

  /// Sleep series label.
  String get sleepLabel => _t('Sleep (hours)', 'النوم (ساعة)');

  /// HRV series label.
  String get hrvLabel =>
      _t('Heart-rate variability HRV (ms)', 'نبض القلب HRV (مللي ثانية)');

  /// Not-enough-samples caption.
  String get trendsNotEnough => _t(
    'Not enough readings yet.',
    'لا توجد قراءات كافية بعد.',
  );

  /// Sleep semantics summary.
  String trendsSemanticsSleep(String latest, String? change) => change == null
      ? _t('Latest sleep $latest hours', 'أحدث نوم $latest ساعة')
      : _t(
          'Latest sleep $latest hours, $change percent change over the recent '
              'window',
          'أحدث نوم $latest ساعة، تغيّر $change بالمئة خلال الفترة الأخيرة',
        );

  /// HRV semantics summary.
  String trendsSemanticsHrv(String latest, String? change) => change == null
      ? _t('Latest HRV $latest milliseconds', 'أحدث HRV $latest مللي ثانية')
      : _t(
          'Latest HRV $latest milliseconds, $change percent change over the '
              'recent window',
          'أحدث HRV $latest مللي ثانية، تغيّر $change بالمئة خلال الفترة '
              'الأخيرة',
        );

  /// Trends error title.
  String get trendsErrorTitle =>
      _t('Couldn’t load your trends', 'تعذر تحميل الاتجاهات');

  /// Synced sample source caption.
  String wearableSource(String source) => _t(
    'Data source: $source',
    'مصدر البيانات: $source',
  );

  // ------------------------------------------------------------ Habits card

  /// Habits section title.
  String get habitsTitle => _t('Your habits in progress', 'عاداتك قيد البناء');

  /// Capacity indicator copy.
  String capacityLabel(int count, int max) => _t(
    'Active habits $count of $max',
    'العادات النشطة $count من $max',
  );

  /// Capacity-full guidance.
  String get capacityFullNote => _t(
    'Both slots are full — new habits wait in the incubator',
    'اكتملت السعتان — العادات الجديدة تنتظر في الحاضنة',
  );

  /// Habits empty title.
  String get habitsEmptyTitle => _t('Start one tiny habit', 'ابدأ عادة صغيرة');

  /// Habits empty guidance.
  String get habitsEmptyMessage => _t(
    'A habit under two minutes, tied to a moment in your day.',
    'عادة لا تتجاوز دقيقتين، مربوطة بلحظة من يومك.',
  );

  /// Add-habit CTA.
  String get habitsAddCta => _t('Add habit', 'أضف عادة');

  /// Maintenance rung label.
  String get maintenanceTitle => _t('Maintenance', 'مرحلة الصيانة');

  /// Friction-audit prompt after 2 consecutive misses (Doc 03 §3.3).
  String get missedWarning => _t(
    'Two days missed — review what is blocking the habit',
    'فاتك يومان — راجع ما يعيق العادة',
  );

  /// Consistency readout.
  String consistencyLabel(String pct) => _t(
    'Last 14 days consistency: $pct%',
    'اتساق آخر 14 يوماً: $pct%',
  );

  /// Next-stage caption.
  String nextStageLabel(HabitStage? stage) => stage == null
      ? _t('Next stage: none yet', 'لا مرحلة تالية بعد')
      : _t(
          'Next stage: ${stageLabel(stage)}',
          'المرحلة التالية: ${stageLabel(stage)}',
        );

  /// Ladder rung / stage label.
  String stageLabel(HabitStage stage) => switch (stage) {
    HabitStage.incubator => _t('Incubator', 'الحاضنة'),
    HabitStage.seed => _t('Seed', 'بذرة'),
    HabitStage.sprout => _t('Sprout', 'برعم'),
    HabitStage.rooted => _t('Rooted', 'متجذر'),
    HabitStage.maintenance => _t('Maintenance', 'مرحلة الصيانة'),
  };

  /// Ladder horizon caption (Doc 03 §3.1 median 59–66 days).
  String get ladderCaption => _t(
    'A habit becomes automatic over about two months (median 59–66 days)',
    'تتحوّل العادة إلى سلوك تلقائي خلال نحو شهرين (الوسيط 59–66 يوماً)',
  );

  /// BJ Fogg anchor sentence.
  String anchorLine(String anchor, String seedAction) => _t(
    'Right after $anchor: $seedAction',
    'بعد $anchor مباشرة: $seedAction',
  );

  /// Habit momentum semantics.
  String habitMomentumSemantics(String title, int pct) => _t(
    '$title momentum $pct percent',
    'زخم $title $pct بالمئة',
  );

  /// Check-in status label.
  String checkInLabel(HabitCheckInStatus status) => switch (status) {
    HabitCheckInStatus.done => _t('Done', 'أنجزت'),
    HabitCheckInStatus.skipped => _t('Skipped', 'تخطّيت'),
    HabitCheckInStatus.grace => _t('Grace', 'بعذر'),
  };

  /// Habit today status chip prefix.
  String habitTodayLabel(HabitCheckInStatus status) => _t(
    'Today: ${checkInLabel(status)}',
    'اليوم: ${checkInLabel(status)}',
  );

  /// Habit logged snackbar.
  String habitLoggedSnack(HabitCheckInStatus status, String clock) {
    final label = switch (status) {
      HabitCheckInStatus.done => _t('Habit logged ✓', 'سُجّلت العادة ✓'),
      HabitCheckInStatus.skipped => _t('Habit skipped', 'تُخطّيت العادة'),
      HabitCheckInStatus.grace => _t('Grace noted', 'سُجّل العذر'),
    };
    return '$label · $clock';
  }

  /// Habit check-in failure snackbar.
  String get habitCheckInError => _t(
    'Couldn’t log the habit — try again',
    'تعذر تسجيل العادة — أعد المحاولة',
  );

  /// Habit check-in undone snackbar.
  String get habitUndoneSnack =>
      _t('Habit check-in undone', 'أُلغي تسجيل العادة');

  /// Habit added to incubator snackbar.
  String get habitAddedToIncubator =>
      _t('Habit added to the incubator', 'انضافت العادة إلى الحاضنة');

  /// Habit started snackbar.
  String get habitStarted => _t('Habit started', 'بدأت العادة');

  /// Habit paused snackbar.
  String get habitPausedSnack => _t('Habit paused', 'أُوقفت العادة مؤقتاً');

  /// Habit resumed snackbar.
  String get habitResumedSnack => _t('Habit resumed', 'أُعيد تفعيل العادة');

  /// Habit deleted snackbar.
  String get habitDeletedSnack => _t('Habit deleted', 'حُذفت العادة');

  /// Habit actions overflow semantics.
  String get habitMoreActions => _t('More actions', 'خيارات إضافية');

  /// Habit history title.
  String get habitHistoryTitle => _t('Last 14 days', 'آخر 14 يوماً');

  /// Habit history semantics.
  String habitHistorySemantics(String title, int done, int total) => _t(
    '$title: $done done in the last $total days',
    '$title: $done يوماً منجزاً في آخر $total يوماً',
  );

  /// Habits error title.
  String get habitsErrorTitle =>
      _t('Couldn’t load your habits', 'تعذر تحميل العادات');

  // --------------------------------------------------------- Incubator card

  /// Incubator section title.
  String get incubatorTitle => _t('Habit incubator', 'حاضنة العادات');

  /// Incubator empty title.
  String get incubatorEmptyTitle => _t(
    'Nothing is waiting in the incubator now',
    'لا شيء ينتظر في الحاضنة الآن',
  );

  /// Incubator empty guide.
  String get incubatorEmptyMessage => _t(
    'New habits wait here when both building slots are full.',
    'ستنتظر العادات الجديدة هنا عندما تكتمل عادتا البناء.',
  );

  /// Unlock criteria caption.
  String unlockLabel(int pct) => _t(
    'Unlocks at $pct% momentum',
    'تفتح عند وصول الزخم إلى $pct%',
  );

  /// Structured unlock explanation for a waiting habit.
  String unlockStructured(String title, int pct, int days) => _t(
    '“$title” has reached $pct% and needs $days more days on target to free a '
        'slot.',
    'عادة «$title» وصلت إلى $pct%، وتحتاج $days يوماً على الهدف لتحرير مكان.',
  );

  /// Generic structured unlock explanation without a title.
  String unlockStructuredGeneric(int pct, int days) => _t(
    'Reach $pct% momentum and $days days on target to free a slot.',
    'تصل العادة إلى $pct% وتحتاج $days يوماً على الهدف لتحرير مكان.',
  );

  /// Blocking habits caption.
  String blockingHabitsLine(List<String> names) => _t(
    'Waiting on: ${names.join('، ')}',
    'في الانتظار: ${names.join('، ')}',
  );

  /// Activate CTA.
  String get activateCta => _t('Start habit', 'ابدأ العادة');

  /// Refusal caption when no slot is free.
  String get activateRefused => _t(
    'Still waiting — one of the building slots is busy.',
    'ما زالت في الانتظار — إحدى مساحتي البناء مشغولة.',
  );

  /// Incubator error title.
  String get incubatorErrorTitle =>
      _t('Couldn’t load the incubator', 'تعذر تحميل الحاضنة');

  // -------------------------------------------------------- Conditions card

  /// Conditions section title.
  String get conditionsTitle => _t(
    'Medical conditions & safety constraints',
    'الحالات الطبية وقيود السلامة',
  );

  /// Conditions error title.
  String get conditionsErrorTitle => _t(
    'Couldn’t load medical conditions',
    'تعذر تحميل الحالات الطبية',
  );

  /// Conditions empty title.
  String get conditionsEmptyTitle =>
      _t('No medical conditions recorded yet', 'لم تسجّل حالات طبية بعد');

  /// Conditions empty guidance.
  String get conditionsEmptyMessage => _t(
    'Add your condition so we can offer safer recommendations.',
    'أضف حالتك لنقدّم توصيات أكثر أماناً.',
  );

  /// Add-condition CTA.
  String get conditionsAddCta => _t('Add condition', 'أضف حالة');

  /// Contraindications title.
  String get contraindicationsTitle =>
      _t('Active safety rules today', 'قيود السلامة النشطة اليوم');

  /// Contraindications error title.
  String get contraindicationsErrorTitle => _t(
    'Couldn’t load safety constraints',
    'تعذر تحميل قيود السلامة',
  );

  /// Contraindications empty copy.
  String get contraindicationsEmpty => _t(
    'No safety constraints apply today.',
    'لا توجد قيود سلامة تنطبق اليوم.',
  );

  /// Active condition chip.
  String get conditionActiveLabel => _t('Active', 'نشطة');

  /// Paused condition chip.
  String get conditionPausedLabel => _t('Paused', 'موقوفة مؤقتاً');

  /// Pause toggle CTA.
  String get pauseConditionCta => _t('Pause', 'أوقِف مؤقتاً');

  /// Resume toggle CTA.
  String get resumeConditionCta => _t('Resume', 'أعد التفعيل');

  /// Constraints field label.
  String get constraintsLabel => _t('Safety constraints', 'قيود السلامة');

  /// Known constraint key label.
  String constraintLabel(String key) => switch (key) {
    'no_high_impact_running' => _t(
      'No high-impact running',
      'تجنّب الجري عالي التأثير',
    ),
    _ => _t('Custom rule: $key', 'قاعدة مخصصة: $key'),
  };

  /// Edit CTA.
  String get editCta => _t('Edit', 'عدّل');

  /// Delete CTA.
  String get deleteCta => _t('Delete', 'احذف');

  /// Delete confirmation title.
  String get deleteConfirmTitle =>
      _t('Delete this condition?', 'هل تريد حذف هذه الحالة؟');

  /// Delete confirmation body.
  String get deleteConfirmBody => _t(
    'Its safety constraints will no longer apply after deletion.',
    'لن تُطبَّق قيود السلامة المرتبطة بها بعد الحذف.',
  );

  /// Editor sheet title (new).
  String get conditionEditorTitleNew => _t('Add condition', 'أضف حالة');

  /// Editor sheet title (edit).
  String get conditionEditorTitleEdit => _t('Edit condition', 'عدّل الحالة');

  /// Condition name label.
  String get conditionNameLabel => _t('Condition name', 'اسم الحالة');

  /// Category label.
  String get categoryLabel => _t('Category', 'الفئة');

  /// Severity label.
  String get severityLabel => _t('Severity', 'درجة الشدة');

  /// Condition name validation error.
  String get conditionNameError =>
      _t('Enter a condition name', 'أدخل اسم الحالة');

  /// Custom rule key label.
  String get customRuleLabel =>
      _t('Other safety rule (advanced)', 'قاعدة سلامة أخرى (للمتقدّمين)');

  /// Save condition CTA.
  String get saveCondition => _t('Save condition', 'احفظ الحالة');

  /// Condition save error.
  String get conditionSaveError => _t(
    'Couldn’t save the condition. Try again.',
    'تعذر حفظ الحالة. أعد المحاولة.',
  );

  /// Category label for wire values.
  String categoryOptionLabel(String wire) => switch (wire) {
    'chronic' => _t('Chronic', 'مزمنة'),
    'temporary' => _t('Temporary', 'مؤقتة'),
    'latent' => _t('Latent', 'كامنة'),
    _ => wire,
  };

  /// Severity label for wire values.
  String severityOptionLabel(String wire) => switch (wire) {
    'active' => _t('Active', 'نشطة'),
    'recovering' => _t('Recovering', 'في التعافي'),
    'mild' => _t('Mild', 'خفيفة'),
    'moderate' => _t('Moderate', 'متوسطة'),
    'severe' => _t('Severe', 'شديدة'),
    _ => wire,
  };

  /// Mandatory non-diagnostic wellness disclaimer (Doc 06 §5.3-4).
  String get disclaimer => _t(
    'Educational tracking only — this is not a diagnosis or medical advice. '
        'Always consult your doctor or pharmacist before changing any '
        'condition or medication.',
    'للاطلاع التعليمي فقط — هذا ليس تشخيصاً ولا نصيحة طبية. استشر طبيبك أو '
        'صيدليك قبل تغيير أي حالة أو دواء.',
  );

  // ---------------------------------------------------------- Wearable card

  /// Wearable section title.
  String get wearableTitle => _t(
    'Wearable & custom data ingest',
    'الجهاز القابل للارتداء واستقبال البيانات المخصص',
  );

  /// Connected state.
  String get wearableConnected =>
      _t('Connected to Apple Health', 'متصل بـ Apple Health');

  /// Connected with last-sync clock.
  String wearableLastSynced(String clock) => _t(
    'Connected to Apple Health · last synced $clock',
    'متصل بـ Apple Health · آخر مزامنة $clock',
  );

  /// Needs-permission state.
  String get wearableNeedsPermission =>
      _t('We need Apple Health permission', 'نحتاج إذن Apple Health');

  /// Connect CTA.
  String get wearableConnectCta =>
      _t('Connect Apple Health', 'اربط Apple Health');

  /// Other-platform title.
  String get wearableOtherTitle =>
      _t('Available on iPhone', 'متاح على الآيفون');

  /// Other-platform message.
  String get wearableOtherMessage => _t(
    'Apple Health data syncs on iPhone, and you can send your custom device '
        'data from any device.',
    'تتزامن بيانات Apple Health على الآيفون، ويمكنك إرسال بيانات جهازك '
        'المخصص من أي جهاز.',
  );

  /// Quiet synced-data summary for desktop.
  String get wearableOtherQuiet => _t(
    'Synced Apple Health data appears here.',
    'تظهر بيانات Apple Health المتزامنة هنا',
  );

  /// Advanced disclosure toggle.
  String get wearableAdvancedToggle => _t('Advanced', 'خيارات متقدمة');

  /// DIY ingest title.
  String get wearableIngestTitle =>
      _t('Custom data ingest link', 'رابط إرسال البيانات المخصص');

  /// DIY webhook route (shown only in advanced disclosure).
  String get wearableIngestEndpoint =>
      'POST /api/v1/integrations/biometrics/ingest';

  /// DIY webhook header hint.
  String get wearableIngestHint => _t(
    'Send the bearer token with X-Device-Id and Idempotency-Key headers, or '
        'copy the ready command from here.',
    'أرسل رمز المصادقة (Bearer) مع ترويسات X-Device-Id وIdempotency-Key، أو '
        'انسخ الأمر الجاهز من هنا.',
  );

  /// Ingest token title.
  String get wearableTokenTitle =>
      _t('Data ingest token', 'رمز إرسال البيانات');

  /// Create token CTA.
  String get wearableTokenCta => _t('Create token', 'أنشئ رمزاً');

  /// Revoke token CTA.
  String get wearableTokenRevoke => _t('Revoke token', 'ألغِ الرمز');

  /// Active token line.
  String get wearableTokenActive => _t(
    'Token is active — send data from your custom device.',
    'الرمز نشط — أرسل البيانات من جهازك المخصص',
  );

  /// Token creation unavailable (backend not deployed yet).
  String get wearableTokenUnavailable => _t(
    'Token creation isn’t available right now.',
    'إنشاء الرمز غير متاح حالياً',
  );

  /// Token created snackbar.
  String get wearableTokenCreated =>
      _t('Token copied — save it now', 'نُسخ الرمز — احفظه الآن');

  /// Token error snackbar.
  String get wearableTokenError =>
      _t('Couldn’t update the token', 'تعذر تحديث الرمز');

  /// Wearable error title.
  String get wearableErrorTitle => _t(
    'Couldn’t read wearable status',
    'تعذر قراءة حالة الجهاز القابل للارتداء',
  );

  // -------------------------------------------------------- Add habit sheet

  /// Add habit sheet title.
  String get addHabitTitle =>
      _t('New habit in progress', 'عادة جديدة قيد البناء');

  /// Edit habit sheet title.
  String get editHabitTitle => _t('Edit habit', 'عدّل العادة');

  /// Habit name label.
  String get habitNameLabel => _t('Habit name', 'اسم العادة');

  /// Anchor field label.
  String get anchorLabel => _t('After which moment?', 'بعد أي لحظة؟');

  /// Anchor hint.
  String get anchorHint => _t('e.g. Fajr', 'مثال: بعد الفجر');

  /// Seed action label.
  String get seedActionLabel => _t(
    'Tiny version (under two minutes)',
    'النسخة المصغّرة (أقل من دقيقتين)',
  );

  /// Target action label.
  String get targetActionLabel =>
      _t('Full version of the habit', 'النسخة الكاملة للعادة');

  /// Habit name validation error.
  String get habitNameError => _t('Enter a habit name', 'أدخل اسم العادة');

  /// Anchor validation error.
  String get anchorError => _t(
    'Describe the moment the habit follows',
    'صف اللحظة التي تليها العادة',
  );

  /// Seed action validation error.
  String get seedError => _t('Describe the tiny version', 'صف النسخة المصغّرة');

  /// Target action validation error.
  String get targetError =>
      _t('Describe the full version', 'صف النسخة الكاملة');

  /// Save habit CTA.
  String get saveHabit => _t('Save habit', 'احفظ العادة');

  /// Incubator routing notice.
  String get incubatorNotice => _t(
    'When both building slots are full, the new habit waits in the incubator.',
    'عندما تكتمل عادتا البناء تنتظر العادة الجديدة في الحاضنة.',
  );

  /// Pillar field label.
  String get pillarLabel => _t('Life pillar', 'المحور');

  /// Pillar list unavailable error.
  String get pillarUnavailable => _t(
    'Couldn’t load your pillars. Check your connection and try again.',
    'تعذر تحميل ركائزك. تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Save habit failure copy.
  String get habitSaveError => _t(
    'Couldn’t save the habit. Try again.',
    'تعذر حفظ العادة. أعد المحاولة.',
  );

  /// Pillar label for known keys.
  String pillarOptionLabel(String key) => switch (key) {
    'health' => _t('Health', 'الصحة'),
    'spiritual' => _t('Faith / spirituality', 'الدين / الروحانيات'),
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
  String get sectionRegimenLabs => _t('Regimen & Labs', 'الأدوية والتحاليل');

  /// Today Home Card 4 regimen section title.
  String get regimenCardTitle => _t('Today’s medication', 'أدويتك اليوم');

  /// Take All in Slot CTA.
  String get takeAllInSlot => _t('Log all', 'سجّل الكل');

  /// Take All in Slot with count.
  String takeAllCount(int count) => _t(
    'Log all ($count)',
    'سجّل الكل ($count)',
  );

  /// Take CTA on a dose.
  String get doseTakeCta => _t('Take', 'خُذ');

  /// Skip CTA on a dose.
  String get doseSkipCta => _t('Skip', 'تخطَّ');

  /// Undo CTA on a dose.
  String get doseUndoCta => _t('Undo', 'تراجع');

  /// Slot group label for the wire/group key.
  String slotGroupLabel(SlotGroupKey key) => switch (key) {
    SlotGroupKey.morningFasted => _t(
      'Morning, empty stomach',
      'صباحاً على معدة فارغة',
    ),
    SlotGroupKey.withLunch => _t('With lunch', 'مع الغداء'),
    SlotGroupKey.beforeSleep => _t('Before sleep', 'قبل النوم'),
    SlotGroupKey.fixedTime => _t('Fixed time', 'وقت محدد'),
    SlotGroupKey.unscheduled => _t('Unscheduled', 'غير مجدول'),
  };

  /// Dose status chip label.
  String doseStatusLabel(DoseStatus status) => switch (status) {
    DoseStatus.taken => _t('Taken', 'أخذتها'),
    DoseStatus.late => _t('Taken late', 'أخذتها متأخرة'),
    DoseStatus.skipped => _t('Skipped', 'تخطّيتها'),
    DoseStatus.missed => _t('Missed', 'فاتت'),
    DoseStatus.pending => _t('Not taken', 'لم تأخذها'),
  };

  /// Taken timestamp caption (`Taken · 07:05`).
  String doseTakenAt(String clock) => _t('Taken · $clock', 'أخذتها · $clock');

  /// Slot pill semantics label.
  String doseSemantics(String name, String statusLabel) =>
      _t('$name, $statusLabel', '$name، $statusLabel');

  /// Take All in Slot semantics label.
  String takeAllSemantics(String groupLabel) =>
      _t('Log every dose in $groupLabel', 'سجّل كل جرعات $groupLabel');

  /// Dose amount line (`50 mcg`).
  String doseAmountLine(String amount, String unit) {
    final trimmedAmount = amount.trim();
    final trimmedUnit = unit.trim();
    if (trimmedAmount.isEmpty) return trimmedUnit;
    if (trimmedUnit.isEmpty) return trimmedAmount;
    return '$trimmedAmount $trimmedUnit';
  }

  /// Today's dose progress.
  String regimenTodayProgress(int taken, int total) =>
      _t('$taken of $total taken', 'أخذت $taken من $total');

  /// Next dose line.
  String nextDoseLine(String name, String clock) =>
      _t('Next dose: $name · $clock', 'الجرعة القادمة: $name · $clock');

  /// Dose take snackbar.
  String get doseTakenSnack => _t('Dose logged ✓', 'أُخذت الجرعة ✓');

  /// Dose skip snackbar.
  String get doseSkippedSnack => _t('Dose skipped', 'تُخطّيت الجرعة');

  /// Dose undo snackbar.
  String get doseUndoneSnack => _t('Dose log undone', 'أُلغي تسجيل الجرعة');

  /// Dose error snackbar.
  String get doseErrorSnack => _t(
    'Couldn’t log the dose — try again',
    'تعذر تسجيل الجرعة — أعد المحاولة',
  );

  /// Offline queue snackbar.
  String get doseOfflineQueuedSnack => _t(
    'You’re offline — your logs are saved locally and synced later',
    'أنت غير متصل — سنحفظ تسجيلاتك محلياً ونزامنها لاحقاً',
  );

  /// Active regimen editor title (new).
  String get addRegimenTitle => _t('Add medication', 'أضف دواءً');

  /// Active regimen editor title (edit).
  String get editRegimenTitle => _t('Edit medication', 'عدّل الدواء');

  /// Fasted buffer countdown pill (Doc 07 §6.7-60 wording family).
  String fastedBufferPill(int minutes) => _t(
    'Fasted window · Coffee or food is safe after $minutes min',
    'فاصل الصيام · يمكنك شرب القهوة أو الطعام بعد $minutes دقيقة',
  );

  /// Fasted buffer pill semantics label.
  String fastedBufferSemantics(String name, int minutes) => _t(
    'Fasted window after $name. Coffee or food is safe after $minutes '
        'minutes.',
    'فاصل الصيام بعد $name. يمكنك شرب القهوة أو تناول الطعام بعد $minutes '
        'دقيقة.',
  );

  /// Regimen & Labs section title.
  String get regimenTabTitle => _t('Regimen & Labs', 'الأدوية والتحاليل');

  /// Regimen section loading line.
  String get regimenLoading =>
      _t('Loading your medications…', 'جارٍ تحميل أدويتك…');

  /// Regimen section empty title.
  String get regimenEmptyTitle =>
      _t('Add your first medication', 'أضف أول دواء');

  /// Regimen section empty guidance.
  String get regimenEmptyMessage => _t(
    'Add your medications and supplements and we’ll schedule them with safe '
        'spacing.',
    'أضف أدويتك ومكمّلاتك وسنرتّب مواعيدها ونحفظ الفواصل الآمنة بينها.',
  );

  /// Regimen section empty CTA.
  String get regimenEmptyCta => _t('Add medication', 'أضف دواءً');

  /// Regimen section error title.
  String get regimenErrorTitle =>
      _t('Couldn’t load your medications', 'تعذر تحميل أدويتك');

  /// Regimen section generic guidance/error message.
  String get regimenErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Mandatory non-diagnostic regimen disclaimer (Doc 07 §6.7-61,
  /// Doc 03 §3.4-8).
  String get regimenDisclaimer => _t(
    'Educational tracking and standard spacing checks only — always consult '
        'your doctor or pharmacist before changing any medication or '
        'supplement dose.',
    'تتبع تعليمي وفحص قياسي للتباعد فقط — استشر طبيبك أو صيدليك دائماً قبل '
        'تغيير جرعة أي دواء أو مكمّل.',
  );

  /// Daily stack card title (sub-tab).
  String get regimenStackCardTitle =>
      _t('My daily medications', 'أدويتي اليومية');

  /// Add/quiet action for a new regimen.
  String get regimenAddCta => _t('Add', 'أضف');

  /// 24-hour spacing timeline card title.
  String get spacingTimelineTitle =>
      _t('Today’s times and safe spacing', 'مواعيد اليوم وفواصلها الآمنة');

  /// Timeline show/hide toggle.
  String get timelineShow => _t('Show timeline', 'اعرض الخط الزمني');

  /// Timeline collapse toggle.
  String get timelineHide => _t('Hide timeline', 'أخفِ الخط الزمني');

  /// Spacing timeline semantics summary.
  String spacingTimelineSemantics(int conflicts) => conflicts == 0
      ? _t(
          'Today’s schedule timeline with no conflicts.',
          'خط زمني لمواعيد اليوم بلا تعارضات.',
        )
      : _t(
          'Today’s schedule timeline with $conflicts conflicts.',
          'خط زمني لمواعيد اليوم مع $conflicts تعارضات.',
        );

  /// Timeline safe-window segment label.
  String spacingWindowLabel(String name, String clock) =>
      _t('$name · $clock', '$name · $clock');

  /// Timeline conflict marker label.
  String spacingConflictMarker(String a, String b) =>
      _t('$a with $b · conflict', '$a مع $b · تعارض');

  /// Late-dose ripple shift note (fixture #35).
  String rippleShiftLine(String name, String clock) => _t(
    '$name is now at $clock · auto-spaced',
    'أصبح موعد $name $clock · تباعد آمن تلقائي',
  );

  /// Conflict alert card title.
  String get conflictCardTitle =>
      _t('Timing conflict alerts', 'تنبيهات التعارض');

  /// Conflict card error title.
  String get conflictErrorTitle =>
      _t('Couldn’t load timing conflicts', 'تعذر تحميل تعارضات المواعيد');

  /// Quiet no-conflict line.
  String get noConflictsTitle =>
      _t('No conflicts between today’s times', 'لا تعارضات بين مواعيد اليوم');

  /// Quiet no-conflict guidance.
  String get noConflictsMessage => _t(
    'Safe gaps between your times are kept.',
    'الفجوات الآمنة بين مواعيدك محفوظة.',
  );

  /// Conflict headline naming both items.
  String conflictHeadline(String fastedName, String conflictingName) => _t(
    '$fastedName conflicts with $conflictingName',
    'تعارض $fastedName مع $conflictingName',
  );

  /// Severity chip for a conflict.
  String conflictSeverity(bool critical) => critical
      ? _t('Conflict with an essential medication', 'تعارض مع دواء أساسي')
      : _t('Absorption conflict', 'تعارض في الامتصاص');

  /// Required gap line.
  String requiredGapLabel(int minutes) => _t(
    'Leave at least ${_gapEn(minutes)} between them',
    'اترك بينهما ${_gapAr(minutes)} على الأقل',
  );

  String _gapEn(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    final hourPart = hours > 0 ? _enCount(hours, 'hour', 'hours') : '';
    final restPart = rest > 0 ? _enCount(rest, 'minute', 'minutes') : '';
    if (hourPart.isNotEmpty && restPart.isNotEmpty) {
      return '$hourPart $restPart';
    }
    return hourPart.isNotEmpty ? hourPart : restPart;
  }

  String _gapAr(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    final hourPart = hours > 0
        ? _arCount(hours, ['ساعة واحدة', 'ساعتان', 'ساعات', 'ساعة'])
        : '';
    final restPart = rest > 0
        ? _arCount(rest, ['دقيقة واحدة', 'دقيقتان', 'دقائق', 'دقيقة'])
        : '';
    if (hourPart.isNotEmpty && restPart.isNotEmpty) {
      return '$hourPart و$restPart';
    }
    return hourPart.isNotEmpty ? hourPart : restPart;
  }

  /// Safe-from proposal line.
  String safeFromLabel(String clock) => _t(
    'The dose can be taken from $clock',
    'يمكن أخذ الجرعة بدءاً من $clock',
  );

  /// Proposal arrow line (`Name → anchor · 14:30`).
  String proposalLine(String name, String target, String? clock) =>
      clock == null
      ? _t('Move $name to $target', 'انقل $name إلى $target')
      : _t(
          'Move $name to $target · $clock',
          'انقل $name إلى $target · $clock',
        );

  /// One-tap Auto-Space Safely CTA (Doc 07 §6.7-61).
  String get autoSpaceCta => _t('Re-space times safely', 'رتّب المواعيد بأمان');

  /// Safe-stack proposals heading.
  String get proposalsHeading =>
      _t('Proposed safe order', 'الترتيب الآمن المقترح');

  /// Schedule re-spaced snackbar.
  String get scheduleResavedSnack =>
      _t('Times were re-spaced ✓', 'أُعيد ترتيب المواعيد ✓');

  /// Regimen saved snackbar.
  String get regimenSavedSnack => _t('Medication saved ✓', 'حُفظ الدواء ✓');

  /// Regimen paused snackbar.
  String get regimenPausedSnack =>
      _t('Medication paused', 'أُوقف الدواء مؤقتاً');

  /// Regimen resumed snackbar.
  String get regimenResumedSnack =>
      _t('Medication resumed', 'أُعيد تفعيل الدواء');

  /// Regimen deleted snackbar.
  String get regimenDeletedSnack => _t('Medication deleted', 'حُذف الدواء');

  /// Pause regimen CTA.
  String get pauseRegimenCta => _t('Pause', 'أوقِف مؤقتاً');

  /// Resume regimen CTA.
  String get resumeRegimenCta => _t('Resume', 'أعد التفعيل');

  /// Delete regimen CTA.
  String get deleteRegimenCta => _t('Delete medication', 'احذف الدواء');

  /// Delete regimen confirm title.
  String get deleteRegimenConfirmTitle =>
      _t('Delete this medication?', 'هل تريد حذف هذا الدواء؟');

  /// Delete regimen confirm body.
  String get deleteRegimenConfirmBody => _t(
    'Its times will disappear from your daily plan.',
    'ستختفي مواعيده من جدولك اليومي.',
  );

  /// Schedule/timing field label.
  String get regimenScheduleLabel => _t('Schedule', 'المواعيد');

  /// Clear schedule field action.
  String get clearScheduleCta => _t('No fixed time', 'بدون وقت محدد');

  /// Anchor label for a timing-anchor wire value.
  String timingAnchorOptionLabel(String wire) => switch (wire) {
    'upon_waking_fasted' => _t(
      'Upon waking (empty stomach)',
      'عند الاستيقاظ (على معدة فارغة)',
    ),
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
    'with_meal' => _t('With food', 'مع الطعام'),
    'with_fatty_meal' => _t('With a fatty meal', 'مع وجبة دسمة'),
    'any' => _t('No restriction', 'بدون قيد'),
    _ => wire.replaceAll('_', ' '),
  };

  /// Urgency-tier label for a wire value.
  String regimenTypeOptionLabel(String wire) => switch (wire) {
    'prescription_critical' => _t(
      'Essential medication (critical)',
      'دواء أساسي (حرج)',
    ),
    'daily_supplement' => _t('Daily supplement', 'مكمل يومي'),
    'temporary_course' => _t('Temporary course', 'علاج مؤقت'),
    'as_needed_prn' => _t('As needed', 'عند الحاجة'),
    _ => wire.replaceAll('_', ' '),
  };

  // ---------------------------------------------------- Stock & Refill

  /// Stock card title.
  String get stockTitle => _t('Stock & refill', 'المخزون والتعبئة');

  /// Stock card error title.
  String get stockErrorTitle =>
      _t('Couldn’t load your stock', 'تعذر تحميل المخزون');

  /// Stock empty line.
  String get stockEmptyTitle =>
      _t('You haven’t tracked stock yet', 'لم نتتبّع مخزونك بعد');

  /// Stock empty line guidance.
  String get stockEmptyMessage => _t(
    'Add the remaining pills when adding a medication so we can show refill '
        'reminders.',
    'أضف عدد الأقراص المتبقية عند إضافة الدواء لنعرض لك موعد إعادة التعبئة.',
  );

  /// Stock warnings heading when due.
  String stockWarningsDue(int count) => _t(
    'Stock alerts ($count)',
    'تنبيهات المخزون ($count)',
  );

  /// Show all stock toggle.
  String get stockShowAll => _t('Show all medications', 'عرض كل الأدوية');

  /// Pills left count.
  String stockCount(int pills) {
    if (!isArabic) {
      return pills == 1 ? '1 pill left' : '$pills pills left';
    }
    final n = pills.abs();
    if (n == 1) return 'بقي قرص واحد';
    if (n == 2) return 'بقي قرصان';
    if (n >= 3 && n <= 10) return 'بقيت $pills أقراص';
    return 'بقي $pills قرصاً';
  }

  /// Estimated days left.
  String stockDaysLeft(int days) {
    if (!isArabic) {
      return days == 1 ? 'About 1 day left' : 'About $days days left';
    }
    final n = days.abs();
    if (n == 1) return 'يكفي نحو يوم';
    if (n == 2) return 'يكفي نحو يومين';
    if (n >= 3 && n <= 10) return 'يكفي نحو $days أيام';
    return 'يكفي نحو $days يوماً';
  }

  /// Refill due pill label.
  String get refillDuePill => _t('Time to refill', 'حان وقت إعادة التعبئة');

  /// Restock CTA label.
  String restockCta(int pills) {
    if (!isArabic) {
      return pills == 1 ? 'Restock (+1 pill)' : 'Restock (+$pills pills)';
    }
    final n = pills.abs();
    final amount = n == 1
        ? 'قرص واحد'
        : (n == 2
              ? 'قرصان'
              : (n >= 3 && n <= 10 ? '$pills أقراص' : '$pills قرصاً'));
    return 'أعد التعبئة (+$amount)';
  }

  /// Estimated pack cost caption (exact decimal string, no math).
  String stockCostLabel(String egp) => _t(
    'Estimated cost: EGP $egp',
    'التكلفة التقديرية: $egp ج.م',
  );

  // ---------------------------------------------------- Lab panels

  /// Labs card title.
  String get labsTitle => _t(
    'Lab results & Doctor Summary',
    'التحاليل وملخص الطبيب',
  );

  /// Labs error title.
  String get labsErrorTitle =>
      _t('Couldn’t load lab results', 'تعذر تحميل نتائج التحاليل');

  /// Labs empty title.
  String get labsEmptyTitle =>
      _t('No lab results recorded yet', 'لم تسجّل تحاليل بعد');

  /// Labs empty guidance.
  String get labsEmptyMessage => _t(
    'Record a test to track its value against the normal range.',
    'سجّل تحليلاً لتتابع قيمته مقابل النطاق الطبيعي.',
  );

  /// Add lab result CTA.
  String get labsAddCta => _t('Add lab result', 'أضف نتيجة تحليل');

  /// In-range chip.
  String get labInRange => _t('Within range', 'ضمن النطاق');

  /// Out-of-range chip.
  String get labOutOfRange => _t('Outside range', 'خارج النطاق');

  /// Reference band caption.
  String labReferenceRange(String range) =>
      _t('Normal range: $range', 'النطاق الطبيعي: $range');

  /// Delta line (`-0.9 vs previous`).
  String labDelta(String delta) =>
      _t('Change from previous: $delta', 'التغيّر عن السابق: $delta');

  /// Tested date caption.
  String labTestedLabel(String date) =>
      _t('Tested $date', 'تاريخ التحليل: $date');

  /// Next-due caption.
  String labNextDue(String date) =>
      _t('Next test: $date', 'التحليل القادم: $date');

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

  /// Lab detail sheet title.
  String get labDetailTitle => _t('Lab result details', 'تفاصيل التحليل');

  /// Lab edit title.
  String get labEditTitle => _t('Edit lab result', 'عدّل نتيجة التحليل');

  /// Lab notes label.
  String get labNotesLabel => _t('Notes', 'ملاحظات');

  /// Previous value label.
  String get labPreviousLabel => _t('Previous value', 'القيمة السابقة');

  /// Lab delete confirm title.
  String get labDeleteConfirmTitle =>
      _t('Delete this result?', 'هل تريد حذف هذه النتيجة؟');

  /// Lab delete confirm body.
  String get labDeleteConfirmBody => _t(
    'It will no longer appear in your trends or the doctor summary.',
    'لن تظهر في اتجاهاتك ولا في ملخص الطبيب.',
  );

  /// Lab date validation error.
  String get labDateError =>
      _t('Enter the date as YYYY-MM-DD', 'أدخل التاريخ بصيغة يوم/شهر/سنة');

  /// Reference range validation error.
  String get labRefError => _t(
    'Normal high must be greater than normal low',
    'أعلى قيمة طبيعية يجب أن تكون أكبر من أقل قيمة',
  );

  /// Lab saved snackbar.
  String get labSavedSnack => _t('Lab result saved ✓', 'حُفظت نتيجة التحليل ✓');

  /// Lab deleted snackbar.
  String get labDeletedSnack => _t('Lab result deleted', 'حُذفت نتيجة التحليل');

  // ---------------------------------------------------- Doctor Summary

  /// Export Doctor Summary CTA.
  String get doctorSummaryCta =>
      _t('Export Doctor Summary', 'صدّر ملخص الطبيب');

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
  String get doctorSummaryCopied => _t(
    'Summary copied — paste it into any app',
    'نُسخ الملخص — الصقه في أي تطبيق',
  );

  /// Share summary CTA.
  String get doctorSummaryShare => _t('Share', 'شارك');

  /// Language toggle label.
  String get doctorSummaryLanguageLabel => _t('Language', 'اللغة');

  /// Generated-at caption.
  String doctorSummaryGeneratedAt(String date) =>
      _t('Generated $date', 'أُنشئ في $date');

  /// Patient label.
  String get doctorSummaryPatientLabel => _t('Patient', 'المريض');

  /// Biomarker column header.
  String get doctorSummaryColBiomarker => _t('Biomarker', 'المؤشر');

  /// Panel column header.
  String get doctorSummaryColPanel => _t('Panel', 'الفحص');

  /// Value column header.
  String get doctorSummaryColValue => _t('Value', 'القيمة');

  /// Reference column header.
  String get doctorSummaryColReference => _t('Normal range', 'النطاق الطبيعي');

  /// Tested column header.
  String get doctorSummaryColTested => _t('Tested', 'تاريخ التحليل');

  /// Empty summary title.
  String get doctorSummaryEmptyTitle =>
      _t('No results to export yet', 'لا توجد نتائج لتصديرها بعد');

  /// Empty summary guidance.
  String get doctorSummaryEmptyMessage => _t(
    'Add a lab result to build a doctor-ready summary.',
    'أضف نتيجة تحليل لبناء ملخص جاهز لطبيبك.',
  );

  /// Share snackbar.
  String get doctorSummarySharedSnack =>
      _t('Summary copied to share', 'نُسخ الملخص للمشاركة');

  // ---------------------------------------------------- Add/edit sheets

  /// Regimen name field label.
  String get regimenNameLabel => _t('Medication name', 'اسم الدواء');

  /// Regimen name validation error.
  String get regimenNameError =>
      _t('Enter the medication name', 'أدخل اسم الدواء');

  /// Regimen type field label.
  String get regimenTypeFieldLabel => _t('Medication type', 'نوع الدواء');

  /// Ingredients field label.
  String get ingredientsLabel => _t('Active ingredients', 'المكوّنات الفعّالة');

  /// Ingredients hint.
  String get ingredientsHint => _t(
    'e.g. levothyroxine, calcium',
    'مثل: levothyroxine، calcium',
  );

  /// Dose amount field label.
  String get dosageAmountLabel => _t('Dose amount', 'مقدار الجرعة');

  /// Dose unit field label.
  String get dosageUnitLabel => _t('Dose unit (e.g. mcg)', 'الوحدة (مثل ملغ)');

  /// Timing anchor field label.
  String get timingAnchorFieldLabel => _t('Timing', 'التوقيت');

  /// Food rule field label.
  String get foodRuleFieldLabel =>
      _t('How do you take it with food?', 'كيف تأخذه مع الطعام؟');

  /// Fasted buffer field label.
  String get fastedBufferLabel => _t(
    'Wait before coffee or food (minutes)',
    'مدة الانتظار قبل القهوة أو الطعام (دقائق)',
  );

  /// Pills remaining field label.
  String get pillsRemainingLabel => _t('Pills remaining', 'الأقراص المتبقية');

  /// Pack size field label.
  String get packSizeLabel => _t('Pack size', 'حجم العلبة');

  /// Refill threshold field label.
  String get refillThresholdLabel => _t(
    'Alert me before running out by (days)',
    'نبّهني قبل النفاد بـ (أيام)',
  );

  /// Pack cost field label.
  String get packCostLabel => _t(
    'Estimated pack cost (EGP)',
    'التكلفة التقديرية للعلبة (ج.م)',
  );

  /// Save regimen CTA.
  String get saveRegimen => _t('Save medication', 'احفظ الدواء');

  /// Regimen save failure copy.
  String get regimenSaveError => _t(
    'Couldn’t save the medication. Try again.',
    'تعذر حفظ الدواء. أعد المحاولة.',
  );

  /// Add lab result sheet title.
  String get addLabTitle => _t('Add lab result', 'أضف نتيجة تحليل');

  /// Biomarker field label.
  String get biomarkerFieldLabel => _t('Test type', 'نوع التحليل');

  /// Biomarker hint.
  String get biomarkerHint => _t(
    'e.g. TSH, vitamin D, ferritin',
    'مثل: هرمون الغدة الدرقية، فيتامين د، الحديد',
  );

  /// Biomarker validation error.
  String get biomarkerError => _t('Choose a test type', 'اختر نوع التحليل');

  /// Panel name field label.
  String get panelNameLabel =>
      _t('Panel name (optional)', 'اسم الباقة (اختياري)');

  /// Lab value field label.
  String get labValueLabel => _t('Result', 'النتيجة');

  /// Lab value validation error.
  String get labValueError => _t('Enter a valid number', 'أدخل رقماً صحيحاً');

  /// Lab unit field label.
  String get labUnitLabel =>
      _t('Unit (e.g. ng/mL)', 'الوحدة (مثل نانوغرام/مل)');

  /// Reference low field label.
  String get refLowLabel => _t('Normal low', 'أقل قيمة طبيعية');

  /// Reference high field label.
  String get refHighLabel => _t('Normal high', 'أعلى قيمة طبيعية');

  /// Tested date field label.
  String get testedAtLabel => _t('Test date', 'تاريخ التحليل');

  /// Next due field label.
  String get nextDueLabel => _t('Next test date', 'موعد التحليل القادم');

  /// Save lab result CTA.
  String get saveLab => _t('Save lab result', 'احفظ نتيجة التحليل');

  /// Lab save failure copy.
  String get labSaveError => _t(
    'Couldn’t save the lab result. Try again.',
    'تعذر حفظ نتيجة التحليل. أعد المحاولة.',
  );

  // ---------------------------------------------------- Localized labels

  /// Localized biomarker display name.
  String biomarkerName(String key) {
    if (!isArabic) return biomarkerLabel(key);
    final normalized = key.trim().toLowerCase();
    const arabic = {
      'tsh': 'هرمون الغدة الدرقية TSH',
      'free_t4': 'T4 الحر',
      't4': 'T4',
      'vitamin_d': 'فيتامين د',
      'ferritin': 'الفيريتين',
      'b12': 'فيتامين ب12',
      'hba1c': 'السكر التراكمي',
      'ldl': 'الكوليسترول الضار LDL',
      'hdl': 'الكوليسترول النافع HDL',
      'triglycerides': 'الدهون الثلاثية',
      'cholesterol': 'الكوليسترول',
    };
    return arabic[normalized] ?? biomarkerLabel(key);
  }

  static const List<String> _arMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  static const List<String> _enMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Localized short civil date (`1 ديسمبر` / `1 Dec 2026` style with year
  /// only when it differs from the current year).
  String shortDate(DateTime? at) {
    if (at == null) return '—';
    final local = at.toLocal();
    final month = isArabic
        ? _arMonths[local.month - 1]
        : _enMonths[local.month - 1];
    return isArabic ? '${local.day} $month' : '${local.day} $month';
  }

  /// Localized date with year (`1 ديسمبر 2026`).
  String fullDate(DateTime? at) {
    if (at == null) return '—';
    final local = at.toLocal();
    final month = isArabic
        ? _arMonths[local.month - 1]
        : _enMonths[local.month - 1];
    return isArabic
        ? '${local.day} $month ${local.year}'
        : '${local.day} $month ${local.year}';
  }

  /// Localized wall-clock `HH:MM`.
  String clock(DateTime at) => formatClock(at.toLocal());

  String _fmt(double value) {
    final rounded = (value * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toStringAsFixed(1);
  }
}

/// Convenience extension for structured incubator criteria copy.
extension UnlockCriteriaCopy on HealthStrings {
  /// Human sentence for a waiting habit's structured unlock criteria.
  String unlockLine(HabitCard habit) {
    final unlock = habit.unlockExplanation;
    if (unlock == null) return '';
    final pct = unlock.stabilityThresholdPct;
    final days = unlock.continuousTargetDays;
    if (days > 0) {
      final title = habit.title;
      return title.trim().isEmpty
          ? unlockStructuredGeneric(pct, days)
          : unlockStructured(title, pct, days);
    }
    return unlockLabel(pct);
  }
}
