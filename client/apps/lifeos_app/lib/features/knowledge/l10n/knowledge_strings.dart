/// Feature-local bilingual copy for the Knowledge Library feature (EN/AR).
///
/// Kept inside `lib/features/knowledge/` so the TASK-402B Allowed PR Scope
/// stays exact (the shared `lib/l10n/*.arb` files belong to other tasks) —
/// the same convention as `spiritual_relations_strings.dart`,
/// `finance_strings.dart` and `health_strings.dart` (Doc 01 §8-11).
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Knowledge Library copy in both supported languages.
class KnowledgeStrings {
  const KnowledgeStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory KnowledgeStrings.of(BuildContext context) => KnowledgeStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  // ------------------------------------------------------------ Shared shell

  /// Screen title.
  String get title => _t('Knowledge Library', 'المكتبة المعرفية');

  /// Sub-tab label.
  String tabLabel(KnowledgeTab tab) => switch (tab) {
    KnowledgeTab.owned => _t('Owned', 'المملوك'),
    KnowledgeTab.activeSubscriptions => _t(
      'Active Subscriptions',
      'الاشتراكات النشطة',
    ),
    KnowledgeTab.valueSearch => _t('Value Search', 'البحث عن القيمة'),
  };

  /// Loading face guidance.
  String get loading =>
      _t('Loading your Knowledge Library…', 'جارٍ تحميل مكتبتك المعرفية…');

  /// Offline/Cached indicator copy (plan §6 exact copy).
  String get offlineBanner => _t(
    "You're offline — showing your cached library. "
        'It syncs when you reconnect.',
    'أنت غير متصل — نعرض مكتبتك المحفوظة، وستتزامن عند عودة الاتصال.',
  );

  /// Error face title (plan §6 exact copy).
  String get errorTitle => _t(
    'Something went wrong loading your Knowledge Library.',
    'حدث خطأ أثناء تحميل مكتبتك المعرفية.',
  );

  /// Error face guidance.
  String get errorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم حاول مجددًا.',
  );

  /// Shared calm retry label.
  String get retry => _t('Try again', 'حاول مجددًا');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared close label.
  String get close => _t('Close', 'إغلاق');

  // ------------------------------------------------------------ Owned tab

  /// Add an owned resource (empty CTA and populated action).
  String get addItem => _t('Add a book or course', 'أضف كتابًا أو دورة');

  /// Owned tab empty title (plan §6 exact copy).
  String get ownedEmptyTitle => _t('Start your library', 'ابدأ مكتبتك');

  /// Owned tab empty guidance (plan §6 exact copy).
  String get ownedEmptyMessage => _t(
    "Add the books, courses, and skills you already own — they're ranked "
        'against your Active Season.',
    'أضف الكتب والدورات والمهارات التي تملكها — ستُرتَّب حسب أهدافك الحالية.',
  );

  /// Resource type label.
  String itemTypeLabel(KnowledgeItemType type) => switch (type) {
    KnowledgeItemType.book => _t('Book', 'كتاب'),
    KnowledgeItemType.course => _t('Course', 'دورة'),
    KnowledgeItemType.playlist => _t('Playlist', 'قائمة تشغيل'),
    KnowledgeItemType.article => _t('Article', 'مقال'),
    KnowledgeItemType.skill => _t('Skill', 'مهارة'),
  };

  /// Completion percentage line.
  String progressLabel(String pct) => _t('Progress $pct%', 'التقدم $pct%');

  /// Goal Relevance Score line.
  String relevanceLabel(String pct) =>
      _t('Goal relevance $pct%', 'أهمية الهدف $pct%');

  /// Shown before the backend scores an item.
  String get relevanceUnscored => _t('Not scored yet', 'لم تُقيَّم بعد');

  /// One-tap convert action.
  String get convertAction => _t('Convert to action', 'حوّل إلى إجراء');

  /// Experiment status line on an owned card.
  String experimentLabel(KnowledgeExperimentView experiment) =>
      switch (experiment.target) {
        ConvertTarget.sevenDayExperiment => _t(
          'Saved as a 7-day experiment',
          'حُفظت كتجربة 7 أيام',
        ),
        ConvertTarget.microHabit => _t(
          'Saved as a micro-habit',
          'حُفظت كعادة صغيرة',
        ),
        ConvertTarget.clickUpTask => _t(
          'Saved as a ClickUp task',
          'حُفظت كمهمة ClickUp',
        ),
        null => _t('Converted', 'محوَّل'),
      };

  // ------------------------------------------------------ Convert sheet

  /// Convert sheet title.
  String get convertSheetTitle => _t('Convert to action', 'حوّل إلى إجراء');

  /// Convert sheet caption naming the source resource.
  String convertSheetCaption(String itemTitle) => _t(
    "Turn '$itemTitle' into something you'll act on.",
    "حوّل '$itemTitle' إلى خطوة عملية.",
  );

  /// Conversion target label.
  String convertTargetLabel(ConvertTarget target) => switch (target) {
    ConvertTarget.sevenDayExperiment => _t('7-day experiment', 'تجربة 7 أيام'),
    ConvertTarget.microHabit => _t('Micro-habit', 'عادة صغيرة'),
    ConvertTarget.clickUpTask => _t('ClickUp task', 'مهمة ClickUp'),
  };

  /// Optional note hint.
  String get convertNotesHint => _t('Optional note', 'ملاحظة اختيارية');

  /// Convert confirm label.
  String get convertConfirm => _t('Convert', 'حوّل');

  /// Convert failure copy.
  String get convertFailed => _t(
    "Couldn't convert that. Try again.",
    'تعذر التحويل. حاول مجددًا.',
  );

  // ------------------------------------------------------- Intake sheet

  /// Intake sheet title.
  String get intakeSheetTitle => _t('Add to your library', 'أضف إلى مكتبتك');

  /// Intake mode label.
  String get intakeIsbn => _t('ISBN', 'ISBN');

  /// Intake mode label.
  String get intakeUrl => _t('URL', 'رابط');

  /// Intake mode label.
  String get intakeManual => _t('Manual', 'يدوي');

  /// ISBN field hint.
  String get isbnHint => _t('ISBN (type or scan)', 'ISBN (اكتبه أو امسحه)');

  /// Scan barcode action.
  String get scanIsbn => _t('Scan barcode', 'امسح الباركود');

  /// Barcode reading fallback copy.
  String get scanFailed => _t(
    "Couldn't read that barcode. Try again.",
    'تعذرت قراءة الباركود. حاول مجددًا.',
  );

  /// URL field hint.
  String get urlHint => _t('Link (https://…)', 'الرابط (https://…)');

  /// Title field hint.
  String get titleHint => _t('Title', 'العنوان');

  /// Resource type selector caption.
  String get typeSectionLabel => _t('Type', 'النوع');

  /// Topics field hint.
  String get topicsHint => _t(
    'Topics, comma separated (optional)',
    'الموضوعات مفصولة بفواصل (اختياري)',
  );

  /// Save intake label.
  String get saveItem => _t('Add', 'أضف');

  /// Intake failure copy.
  String get saveItemFailed => _t(
    "Couldn't add that. Try again.",
    'تعذرت الإضافة. حاول مجددًا.',
  );

  /// Intake validation copy when the required title is empty.
  String get titleRequired => _t(
    'Add a title so you can find it later.',
    'أضف عنوانًا لتجده لاحقًا.',
  );

  // ------------------------------------------------ Active Subscriptions

  /// Indexed included-courses badge.
  String includedCoursesBadge(int count) => count == 1
      ? _t('1 course included', 'دورة واحدة مشمولة')
      : _t('$count courses included', '$count دورة مشمولة');

  /// Badge when catalog research has not indexed courses yet.
  String get noIncludedCourses =>
      _t('No included courses indexed yet', 'لا دورات مشمولة مفهرسة بعد');

  /// 30-day usage minutes line.
  String usageMinutes(String minutes) => _t(
    '$minutes min used in 30 days',
    '$minutes دقيقة مستخدمة خلال 30 يومًا',
  );

  /// Semantics label for the 30-day usage meter.
  String usageMeterSemantics(String pct) =>
      _t('30-day usage $pct%', 'الاستخدام خلال 30 يومًا $pct%');

  /// Renewal date line.
  String renewsOn(String date) => _t('Renews $date', 'يُجدد $date');

  /// Missing renewal date copy.
  String get renewalUnknown =>
      _t('Renewal date unknown', 'تاريخ التجديد غير معروف');

  /// Billing cycle label.
  String cycleLabel(BillingCycle cycle) => switch (cycle) {
    BillingCycle.weekly => _t('weekly', 'أسبوعي'),
    BillingCycle.monthly => _t('monthly', 'شهري'),
    BillingCycle.quarterly => _t('quarterly', 'ربع سنوي'),
    BillingCycle.yearly => _t('yearly', 'سنوي'),
  };

  /// Cost per cycle line.
  String costLine(String cost, String currency, BillingCycle cycle) => _t(
    '$currency $cost · ${cycleLabel(cycle)}',
    '$currency $cost · ${cycleLabel(cycle)}',
  );

  /// Subscriptions tab empty title.
  String get subscriptionsEmptyTitle =>
      _t('No subscriptions yet', 'لا اشتراكات بعد');

  /// Subscriptions tab empty guidance.
  String get subscriptionsEmptyMessage => _t(
    'Subscriptions detected from Finance appear here with their included '
        'courses and usage.',
    'الاشتراكات المكتشفة من المالية تظهر هنا مع دوراتها المشمولة ومعدل '
        'استخدامها.',
  );

  /// Register-subscription CTA.
  String get registerSubscription =>
      _t('Register a subscription', 'سجّل اشتراكًا');

  /// Register sheet title.
  String get registerSheetTitle =>
      _t('Register a subscription', 'سجّل اشتراكًا');

  /// Provider name hint.
  String get providerHint =>
      _t('Platform name (e.g. Coursera)', 'اسم المنصة (مثل Coursera)');

  /// Billing cycle selector caption.
  String get billingCycleLabel => _t('Billing cycle', 'دورة الفوترة');

  /// Cost hint.
  String get costHint =>
      _t('Cost per cycle (e.g. 299.00)', 'التكلفة لكل دورة (مثل 299.00)');

  /// Currency hint.
  String get currencyHint => _t('Currency (EGP)', 'العملة (EGP)');

  /// Renewal date hint.
  String get nextRenewalHint => _t(
    'Next renewal date YYYY-MM-DD (optional)',
    'تاريخ التجديد القادم YYYY-MM-DD (اختياري)',
  );

  /// Register confirm label.
  String get registerConfirm => _t('Register', 'سجّل');

  /// Register validation copy for a missing provider or invalid cost.
  String get registerInvalid => _t(
    'Add a platform name and a valid cost (e.g. 299.00).',
    'أضف اسم المنصة وتكلفة صحيحة (مثل 299.00).',
  );

  /// Register failure copy.
  String get registerFailed => _t(
    "Couldn't register that. Try again.",
    'تعذر التسجيل. حاول مجددًا.',
  );

  // ------------------------------------------------- Renewal audit card

  /// Audit card prompt line.
  String auditRenews(
    String platform,
    int days,
    String cost,
    String currency,
  ) => days <= 0
      ? _t(
          'Your $platform subscription renews today ($cost $currency).',
          'اشتراك $platform يُجدد اليوم ($cost $currency).',
        )
      : _t(
          'Your $platform subscription renews in $days days ($cost $currency).',
          'اشتراك $platform يُجدد خلال $days أيام ($cost $currency).',
        );

  /// Audit card usage line.
  String auditLogged(String minutes) => _t(
    'You logged $minutes min this month.',
    'سجّلت $minutes دقيقة هذا الشهر.',
  );

  /// Audit card primary action. Names exactly what the merged catalog
  /// contract supports: an included course (it exposes no Goal Relevance
  /// Score — TASK-402B local review finding 6).
  String get queueIncludedCourse =>
      _t('Queue included course', 'أضف دورة مشمولة');

  /// Audit card cancel savings action.
  String cancelAndSave(String annual, String currency) => _t(
    'Cancel & save $annual $currency/year',
    'ألغِ ووفّر $annual $currency سنويًا',
  );

  /// Queue action failure copy.
  String get queueFailed => _t(
    "Couldn't queue the course. Try again.",
    'تعذرت إضافة الدورة. حاول مجددًا.',
  );

  /// Queue action success copy.
  String get queueSuccess => _t(
    'Included course added to your Owned shelf.',
    'أُضيفت الدورة المشمولة إلى رفّ المملوك.',
  );

  /// Cancel guidance sheet title.
  String cancelSheetTitle(String platform) =>
      _t('Cancel $platform', 'إلغاء $platform');

  /// Cancel guidance sheet body.
  String cancelSheetBody(String platform, String annual, String currency) => _t(
    'Cancelling happens in the $platform app or website. Cancelling saves '
        'you $annual $currency a year.',
    'الإلغاء يتم من تطبيق $platform أو موقعه. الإلغاء يوفر لك $annual '
        '$currency سنويًا.',
  );

  // ------------------------------------------------------- Value Search

  /// Idle guidance under the search field.
  String get valueSearchHint => _t(
    'What do you need to learn or buy? We check what you own and already pay '
        'for first.',
    'ما الذي تريد تعلمه أو شراءه؟ نتحقق أولًا مما تملكه وما تدفع مقابله '
        'أصلًا.',
  );

  /// Search field hint.
  String get searchFieldHint =>
      _t('e.g. persuasion, pricing, chess', 'مثال: الإقناع، التسعير، الشطرنج');

  /// Search action tooltip.
  String get searchAction => _t('Search', 'ابحث');

  /// Searching face copy.
  String get searching =>
      _t('Searching what you already own…', 'نبحث فيما تملكه بالفعل…');

  /// Value search error title.
  String get valueErrorTitle =>
      _t("Couldn't finish that value search.", 'تعذر إكمال البحث عن القيمة.');

  /// ROI card title.
  String get roiCardTitle => _t('Value-first result', 'نتيجة قائمة على القيمة');

  /// Tier short label.
  String tierShort(KnowledgeTier tier) => switch (tier) {
    KnowledgeTier.tier1Owned => _t('what you already own', 'ما تملكه بالفعل'),
    KnowledgeTier.tier2ActiveSubscription => _t(
      'included in your subscriptions',
      'مشمول باشتراكاتك',
    ),
    KnowledgeTier.tier3FreeAlternatives => _t(
      'best free alternative',
      'أفضل بديل مجاني',
    ),
    KnowledgeTier.tier4CheapestPaid => _t(
      'best-value paid option',
      'خيار مدفوع بأفضل قيمة',
    ),
  };

  /// Resolved-tier headline.
  String roiResolved(KnowledgeTier? tier) => tier == null
      ? _t('Resolved', 'تم الحل')
      : _t('Start here — ${tierShort(tier)}', 'ابدأ هنا — ${tierShort(tier)}');

  /// Tier 1 section title.
  String get tier1Title => _t('Owned', 'المملوك');

  /// Tier 2 section title.
  String get tier2Title =>
      _t('Included in your subscriptions', 'مشمول باشتراكاتك');

  /// Tier 3 section title.
  String get tier3Title => _t('Best free alternative', 'أفضل بديل مجاني');

  /// Tier 4 section title.
  String get tier4Title => _t('Best paid option', 'أفضل خيار مدفوع');

  /// Tier 2 hit line with the already-paid cost.
  String tier2HitLine(String provider, String cost, String currency) => _t(
    'Included in $provider (you already pay $cost $currency)',
    'مشمول في $provider (تدفع مسبقًا $cost $currency)',
  );

  /// Paid option price line when indexed.
  String paidPriceLine(String price) => _t('Price: $price', 'السعر: $price');

  /// Module 4 remaining budget indicator.
  String budgetRemaining(String remaining, String currency) => _t(
    'Self-Growth budget remaining: $remaining $currency',
    'المتبقي في ميزانية التطوير الذاتي: $remaining $currency',
  );

  /// Budget verdict in favor.
  String get budgetWithin =>
      _t("Within this month's budget", 'ضمن ميزانية هذا الشهر');

  /// Budget verdict over.
  String get budgetExceeded => _t(
    "This would exceed this month's budget",
    'سيتجاوز هذا ميزانية هذا الشهر',
  );

  /// Shown when Tiers 1–3 already resolve the need.
  String get noPurchaseNeeded => _t(
    'No purchase needed — your library and subscriptions already cover this.',
    'لا حاجة للشراء — مكتبتك واشتراكاتك تغطي هذا بالفعل.',
  );
}
