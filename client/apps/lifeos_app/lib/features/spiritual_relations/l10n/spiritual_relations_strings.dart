/// Feature-local bilingual copy for the Deen & Relations feature (EN/AR).
///
/// Kept inside `lib/features/spiritual_relations/` so the TASK-401 Allowed PR
/// Scope stays exact (the shared `lib/l10n/*.arb` files belong to other tasks)
/// — the same convention as `finance_strings.dart` and `health_strings.dart`
/// (Doc 01 §8-11).
library;

import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Deen & Relations copy in both supported languages.
class SpiritualRelationsStrings {
  const SpiritualRelationsStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory SpiritualRelationsStrings.of(BuildContext context) =>
      SpiritualRelationsStrings._(
        Localizations.localeOf(context).languageCode == 'ar',
      );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Screen title.
  String get title => _t('Deen & Relations', 'الدين والصلة');

  /// Shared calm retry label.
  String get retry => _t('Try again', 'حاول مجددًا');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared loading line.
  String get loading =>
      _t('Loading your Deen & Relations…', 'جارٍ تحميل الدين والصلة…');

  /// Offline/Cached indicator copy (plan §6 exact copy).
  String get offlineBanner => _t(
    "You're offline — showing your cached circle. It syncs when you reconnect.",
    'أنت غير متصل — نعرض دائرتك المحفوظة، وستتزامن عند عودة الاتصال.',
  );

  /// Error face title (plan §6 exact copy).
  String get errorTitle => _t(
    'Something went wrong loading your Deen & Relations view.',
    'حدث خطأ أثناء تحميل عرض الدين والصلة.',
  );

  /// Error face guidance.
  String get errorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم حاول مجددًا.',
  );

  /// Empty face title.
  String get emptyTitle =>
      _t('Start your Deen & Relations circle', 'ابدأ دائرة الدين والصلة');

  /// Empty face guidance (plan §6 exact copy).
  String get emptyMessage => _t(
    'Keep your prayers on track and your family ties warm. Add your first '
        'relative to start your cadence circle.',
    'حافظ على صلواتك وأدفأ صلة رحمك. أضف أول قريب لتبدأ دائرة المتابعة.',
  );

  /// Add-relative primary CTA.
  String get addRelative => _t('Add relative', 'أضف قريبًا');

  /// Shared save-failure copy.
  String get saveFailed => _t(
    "Couldn't save that. Try again.",
    'تعذر الحفظ. حاول مجددًا.',
  );

  // ----------------------------------------------------------------- Prayers

  /// Prayer section title.
  String get prayerSectionTitle => _t('Prayer consistency', 'انتظام الصلاة');

  /// Today's prayer logging heading.
  String get prayerTodayTitle => _t("Today's prayers", 'صلوات اليوم');

  /// Prayer display label.
  String prayerLabel(PrayerName prayer) => switch (prayer) {
    PrayerName.fajr => _t('Fajr', 'الفجر'),
    PrayerName.dhuhr => _t('Dhuhr', 'الظهر'),
    PrayerName.asr => _t('Asr', 'العصر'),
    PrayerName.maghrib => _t('Maghrib', 'المغرب'),
    PrayerName.isha => _t('Isha', 'العشاء'),
  };

  /// Prayer status display label.
  String statusLabel(PrayerLogStatus status) => switch (status) {
    PrayerLogStatus.congregation => _t('Congregation', 'جماعة'),
    PrayerLogStatus.ontime => _t('On time', 'في الوقت'),
    PrayerLogStatus.late => _t('Late', 'متأخرة'),
    PrayerLogStatus.missed => _t('Missed', 'فائتة'),
  };

  /// Generic one-tap log action label.
  String get logAction => _t('Log', 'سجّل');

  /// Generic log-interaction action label.
  String get logInteractionAction => _t('Log interaction', 'سجّل تواصلًا');

  /// 3-line pre-meeting brief action label.
  String get briefAction => _t('Brief', 'الموجز');

  /// Prayer log sheet title.
  String logPrayerTitle(PrayerName prayer) => _t(
    'Log ${prayerLabel(prayer)}',
    'سجّل ${prayerLabel(prayer)}',
  );

  /// Gentle analytics insight (rates only, never judgment copy).
  String analyticsLine(String rate) => _t(
    'On nights you slept after 1:00 AM, Fajr was missed $rate% of the time.',
    'في الليالي التي نمتَ بعدها بعد الواحدة، فاتك الفجر بنسبة $rate%.',
  );

  /// Analytics guidance when no paired data exists yet.
  String get analyticsEmpty => _t(
    'Log Fajr and a bedtime to see gentle patterns here.',
    'سجّل الفجر وموعد النوم لترى أنماطًا لطيفة هنا.',
  );

  /// Semantics label for a heat-strip day.
  String heatDaySemantics(String date, int performed, int missed) => _t(
    'Prayer consistency for $date: $performed performed, $missed missed',
    'انتظام الصلاة يوم $date: $performed في الوقت، $missed فائتة',
  );

  // -------------------------------------------------------------- Tiny habits

  /// Tiny habits section title.
  String get tinyHabitsTitle =>
      _t('Quran & Adhkar tiny habits', 'عادات القرآن والأذكار الصغيرة');

  /// Tiny habits caption.
  String get tinyHabitsCaption => _t(
    'Small habits attached to Fajr and breakfast anchors.',
    'عادات صغيرة مرتبطة بالفجر والفطور.',
  );

  /// Open Habits deep view action.
  String get openHabits => _t('Open Habits', 'افتح العادات');

  // --------------------------------------------------------------- Relations

  /// Relatives section title.
  String get relationsTitle =>
      _t('Relatives Circle (Silat al-Rahim)', 'دائرة الأقارب (صلة الرحم)');

  /// Cadence badge label per status (Doc 01 §5-21.3 Green/Amber/Rose).
  String cadenceStatusLabel(CadenceStatus status) => switch (status) {
    CadenceStatus.ok => _t('Contacted recently', 'تم التواصل مؤخرًا'),
    CadenceStatus.dueSoon => _t('Due soon', 'التواصل قريبًا'),
    CadenceStatus.breached => _t('Overdue', 'متأخر عن الموعد'),
  };

  /// Ring display label.
  String ringLabel(Ring ring) => switch (ring) {
    Ring.household => _t('Household', 'المنزل'),
    Ring.closeKin => _t('Close kin', 'الأقارب المقربون'),
    Ring.extendedKin => _t('Extended kin', 'الأقارب'),
    Ring.mentors => _t('Mentors', 'الموجّهون'),
    Ring.professionalNetwork => _t(
      'Professional network',
      'الشبكة المهنية',
    ),
  };

  /// Overdue helper line.
  String daysOverdue(int days) => _t('$days days overdue', 'تأخر $days يومًا');

  /// No enforced cadence caption.
  String get cadenceUnset => _t('No cadence set', 'لا يوجد موعد محدد');

  /// Relatives list empty guidance.
  String get relationsEmpty => _t(
    'No relatives yet — add your first circle contact.',
    'لا أقارب بعد — أضف أول قريب.',
  );

  /// Add-relative sheet title.
  String get addRelativeTitle => _t('Add a relative', 'أضف قريبًا');

  /// Name field hint.
  String get nameHint => _t('Name', 'الاسم');

  /// Ring selector caption.
  String get ringLabelHint => _t('Contact ring', 'حلقة التواصل');

  /// Cadence days field hint.
  String get cadenceHint =>
      _t('Cadence in days (optional)', 'موعد التواصل بالأيام (اختياري)');

  /// Care notes field hint.
  String get notesHint => _t(
    'Care notes (encrypted, optional)',
    'ملاحظات الرعاية (مشفرة، اختيارية)',
  );

  /// Communication style field hint.
  String get styleHint => _t(
    'Preferred contact style (optional)',
    'وسيلة التواصل المفضلة (اختياري)',
  );

  /// Log-interaction sheet title.
  String logInteractionTitle(String name) =>
      _t('Log interaction with $name', 'سجّل تواصلًا مع $name');

  /// Interaction type label.
  String interactionLabel(InteractionType type) => switch (type) {
    InteractionType.visit => _t('Visit', 'زيارة'),
    InteractionType.call => _t('Call', 'اتصال'),
    InteractionType.message => _t('Message', 'رسالة'),
    InteractionType.gift => _t('Gift', 'هدية'),
  };

  /// Interaction summary hint.
  String get interactionSummaryHint => _t('Optional note', 'ملاحظة اختيارية');

  // ------------------------------------------------------------------ Zakat

  /// Zakat card title.
  String get zakatTitle => _t('Zakat Hawl', 'حول الزكاة');

  /// Zakat guidance before the first calculation.
  String get zakatGuidance => _t(
    'Enter the lunar-year start date and your nisab to see exact liquid '
        'zakatable assets from Finance.',
    'أدخل تاريخ بدء الحول والنصاب لرؤية أموالك السائلة القابلة للزكاة بدقة '
        'من المالية.',
  );

  /// Anchor date field hint.
  String get zakatAnchorHint =>
      _t('Hawl start date (YYYY-MM-DD)', 'تاريخ بدء الحول (YYYY-MM-DD)');

  /// Nisab field hint.
  String get zakatNisabHint => _t('Nisab in EGP', 'النصاب بالجنيه');

  /// Calculate action.
  String get zakatCalculate => _t('Calculate Zakat', 'احسب الزكاة');

  /// Invalid input copy.
  String get zakatInvalid => _t(
    'Enter a valid date (YYYY-MM-DD) and a positive nisab amount.',
    'أدخل تاريخًا صحيحًا (YYYY-MM-DD) ومبلغ نصاب موجبًا.',
  );

  /// Calculation failure copy.
  String get zakatFailed => _t(
    "Couldn't calculate Zakat. Try again.",
    'تعذر حساب الزكاة. حاول مجددًا.',
  );

  /// Days remaining until the lunar year completes.
  String zakatDaysRemaining(int days) => _t(
    '$days days until your hawl completes',
    'باقٍ $days يومًا على اكتمال الحول',
  );

  /// Hawl complete line.
  String get zakatComplete => _t('Your hawl is complete', 'اكتمل حولك');

  /// Exact zakat due line.
  String zakatDue(String amount) =>
      _t('Zakat due: EGP $amount', 'الزكاة المستحقة: $amount جنيه');

  /// Below-nisab line.
  String get zakatBelowNisab =>
      _t('Below nisab — no Zakat due.', 'أقل من النصاب — لا زكاة مستحقة.');

  /// Net zakatable total line.
  String zakatNet(String amount) => _t(
    'Zakatable net: EGP $amount',
    'صافي المال القابل للزكاة: $amount جنيه',
  );

  /// Asset breakdown line.
  String zakatBreakdown(String liquid, String semiLiquid) => _t(
    'Liquid EGP $liquid · Semi-liquid EGP $semiLiquid',
    'سائل $liquid جنيه · شبه سائل $semiLiquid جنيه',
  );

  /// Semantics summary of the zakat report.
  String zakatSemantics(ZakatHawlReport report) => isArabic
      ? 'صافي المال القابل للزكاة ${report.netZakatable} جنيه'
      : 'Zakatable net ${report.netZakatable} EGP';
}
