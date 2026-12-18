/// Feature-local bilingual copy for the Knowledge Library feature (EN/AR).
///
/// Kept inside `lib/features/knowledge/` so the TASK-402B Allowed PR Scope
/// stays exact (the shared `lib/l10n/*.arb` files belong to other tasks) —
/// the same convention as `spiritual_relations_strings.dart`,
/// `finance_strings.dart` and `health_strings.dart` (Doc 01 §8-11).
///
/// Arabic copy follows Chapter 5 §6.1 of `SCREEN_RESEARCH.md` (T-P6-08):
/// correct plural rules, localized dates/currency, bidi isolates around
/// Latin/numeric runs, and no false affordances.
library;

import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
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

  static const String _lri = '\u2066';
  static const String _pdi = '\u2069';

  static const List<String> _monthsEn = [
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

  static const List<String> _monthsAr = [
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

  String _t(String en, String ar) => isArabic ? ar : en;

  String _ltr(String value) => '$_lri$value$_pdi';

  // -------------------------------------------------------- Format helpers

  /// Localized short date (`21 Dec 2026` / `‎21‎ ديسمبر ‎2026‎`).
  String formatDate(DateTime date) {
    if (isArabic) {
      return '${_ltr('${date.day}')} ${_monthsAr[date.month - 1]} '
          '${_ltr('${date.year}')}';
    }
    return '${date.day} ${_monthsEn[date.month - 1]} ${date.year}';
  }

  /// Localized currency name for Arabic; the ISO code in English.
  String currencyName(String currency) {
    if (!isArabic) return currency;
    return switch (currency.trim().toUpperCase()) {
      'EGP' => 'جنيهًا مصريًا',
      'USD' => 'دولارًا أمريكيًا',
      'SAR' => 'ريالًا سعوديًا',
      'AED' => 'درهمًا إماراتيًا',
      'EUR' => 'يورو',
      'GBP' => 'جنيهًا إسترلينيًا',
      'KWD' => 'دينارًا كويتيًا',
      'QAR' => 'ريالًا قطريًا',
      _ => _ltr(currency),
    };
  }

  /// Currency + amount with bidi isolation in Arabic (`EGP 299.00` /
  /// `‎299.00‎ جنيهًا مصريًا`).
  String amount(String cost, String currency) =>
      isArabic ? '${_ltr(cost)} ${currencyName(currency)}' : '$currency $cost';

  String _enCount(int count, String singular, String plural) =>
      count == 1 ? '1 $singular' : '$count $plural';

  String _arCount(
    int count, {
    required String one,
    required String two,
    required String few,
    required String many,
  }) {
    if (count == 1) return one;
    if (count == 2) return two;
    if (count >= 3 && count <= 10) return '${_ltr('$count')} $few';
    return '${_ltr('$count')} $many';
  }

  String _arMinutes(String minutes) {
    final n = int.tryParse(minutes.trim());
    if (n == null) return '${_ltr(minutes)} دقيقة';
    return _arCount(
      n,
      one: 'دقيقة واحدة',
      two: 'دقيقتان',
      few: 'دقائق',
      many: 'دقيقة',
    );
  }

  // ------------------------------------------------------------ Shared shell

  /// Screen title.
  String get title => _t('Knowledge Library', 'مكتبة المعرفة');

  /// Sub-tab label.
  String tabLabel(KnowledgeTab tab) => switch (tab) {
    KnowledgeTab.owned => _t('Owned', 'مكتبتي'),
    KnowledgeTab.activeSubscriptions => _t(
      'Subscriptions',
      'اشتراكاتي',
    ),
    KnowledgeTab.valueSearch => _t('Before you buy', 'قبل أن تشتري'),
  };

  /// Library summary counts line.
  String libraryCounts(int items, int subscriptions) {
    if (!isArabic) {
      return '${_enCount(items, 'item', 'items')} · '
          '${_enCount(subscriptions, 'subscription', 'subscriptions')}';
    }
    final itemCount = _arCount(
      items,
      one: 'مادة واحدة',
      two: 'مادتان',
      few: 'مواد',
      many: 'مادة',
    );
    final subscriptionCount = _arCount(
      subscriptions,
      one: 'اشتراك واحد',
      two: 'اشتراكان',
      few: 'اشتراكات',
      many: 'اشتراك',
    );
    return '$itemCount · $subscriptionCount';
  }

  /// Refresh action tooltip.
  String get refreshTooltip => _t('Refresh', 'تحديث');

  /// Global "Search & compare" shortcut label.
  String get searchAndCompare => _t('Search & compare', 'ابحث وقارن');

  /// Loading face guidance.
  String get loading => _t('Loading your library…', 'جارٍ تحميل مكتبتك…');

  /// Offline/Cached indicator copy (Chapter 5 §6.1 exact copy).
  String get offlineBanner => _t(
    "You're offline — showing your cached library. "
        'It refreshes when you reconnect.',
    'أنت غير متصل — نعرض مكتبتك المحفوظة، وستتحدّث عند عودة الاتصال.',
  );

  /// Error face title.
  String get errorTitle => _t(
    "We couldn't load your library.",
    'تعذّر تحميل مكتبتك',
  );

  /// Error face guidance.
  String get errorMessage => _t(
    'Check your connection and try again.',
    'تحقّق من اتصالك ثم أعد المحاولة.',
  );

  /// Shared calm retry label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared close label.
  String get close => _t('Close', 'إغلاق');

  /// Shared undo label.
  String get undo => _t('Undo', 'تراجع');

  // ------------------------------------------------------------ Owned tab

  /// Add an owned resource (empty CTA and header action).
  String get addItem => _t('Add a book or course', 'أضف كتابًا أو دورة');

  /// Owned tab empty title.
  String get ownedEmptyTitle => _t('Start your library', 'ابدأ مكتبتك');

  /// Owned tab empty guidance.
  String get ownedEmptyMessage => _t(
    "Add the books, courses, and skills you already own — we'll rank them "
        'against your current season.',
    'أضف ما تملكه من كتب ودورات ومهارات، وسنرتّبها حسب أولويات موسمك الحالي.',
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
  String progressLabel(String pct) => _t(
    'Progress $pct%',
    'التقدّم: ${_ltr('$pct%')}',
  );

  /// Goal Relevance Score line.
  String relevanceLabel(String pct) => _t(
    'Goal relevance $pct%',
    'ملاءمة هدفك: ${_ltr('$pct%')}',
  );

  /// Shown before the backend scores an item.
  String get relevanceUnscored => _t(
    'Not scored yet',
    'لم نحسب مدى ملاءمتها بعد',
  );

  /// One-tap convert action.
  String get convertAction => _t('Convert to action', 'حوّلها إلى خطوة عملية');

  /// Experiment status line on an owned card.
  String experimentLabel(KnowledgeExperimentView experiment) =>
      switch (experiment.target) {
        ConvertTarget.sevenDayExperiment => _t(
          'Saved as a 7-day experiment',
          'أضفناها كتجربة لـ7 أيام',
        ),
        ConvertTarget.microHabit => _t(
          'Saved as a micro-habit',
          'أضفناها كعادة يومية صغيرة',
        ),
        ConvertTarget.clickUpTask => _t(
          'Saved as a ClickUp task',
          'أضفناها كمهمة في ClickUp',
        ),
        null => _t('Converted', 'تم التحويل'),
      };

  /// Library search field hint.
  String get librarySearchHint => _t('Search your library', 'ابحث في مكتبتك');

  /// Clear-search tooltip.
  String get clearSearch => _t('Clear search', 'مسح البحث');

  /// All-types filter chip.
  String get filterAll => _t('All', 'الكل');

  /// Type filter group label.
  String get filterLabel => _t('Filter by type', 'تصفية حسب النوع');

  /// Sort menu label.
  String get sortLabel => _t('Sort', 'ترتيب');

  /// Sort option label.
  String sortOption(KnowledgeSort sort) => switch (sort) {
    KnowledgeSort.relevance => _t('Goal relevance', 'ملاءمة الهدف'),
    KnowledgeSort.progress => _t('Progress', 'التقدّم'),
    KnowledgeSort.updated => _t('Recently updated', 'آخر تحديث'),
    KnowledgeSort.title => _t('Title (A–Z)', 'العنوان (أ–ي)'),
  };

  /// Shown when search/filter leaves the shelf empty.
  String get noMatchesTitle =>
      _t('No matches in your library', 'لا نتائج في مكتبتك');

  /// No-matches guidance.
  String get noMatchesMessage => _t(
    'Try a different search or clear the filters.',
    'جرّب بحثًا مختلفًا أو امسح عوامل التصفية.',
  );

  /// Clear-filters button.
  String get clearFilters => _t('Clear filters', 'مسح عوامل التصفية');

  /// Open item details action.
  String get openDetails => _t('Open details', 'اعرض التفاصيل');

  /// Item details sheet/panel title.
  String get detailsTitle => _t('Details', 'التفاصيل');

  /// Edit action.
  String get editAction => _t('Edit', 'تعديل');

  /// Delete action.
  String get deleteAction => _t('Delete', 'حذف');

  /// Item overflow menu tooltip.
  String get itemMenuTooltip => _t('More actions', 'المزيد من الإجراءات');

  /// Decrease progress accessibility label.
  String get decreaseProgress => _t('Decrease progress', 'أنقص التقدّم');

  /// Increase progress accessibility label.
  String get increaseProgress => _t('Increase progress', 'زد التقدّم');

  /// Progress update failure.
  String get progressUpdateFailed => _t(
    "We couldn't update your progress. Try again.",
    'عذرًا، تعذّر تحديث التقدّم. حاول مرة أخرى.',
  );

  /// Delete confirmation title.
  String deleteConfirmTitle(String title) =>
      _t('Delete “$title”?', 'حذف «$title»؟');

  /// Delete confirmation body.
  String get deleteConfirmMessage => _t(
    'It will be removed from your library. You can undo right after.',
    'سنزيلها من مكتبتك، ويمكنك التراجع فورًا بعد الحذف.',
  );

  /// Snack after a delete.
  String get deletedSnack =>
      _t('Removed from your library.', 'أزلناها من مكتبتك.');

  /// Delete failure copy.
  String get deleteFailed => _t(
    "We couldn't delete that. Try again.",
    'عذرًا، تعذّر الحذف. حاول مرة أخرى.',
  );

  /// Undo failure copy.
  String get undoFailed => _t(
    "We couldn't restore that. Try again.",
    'عذرًا، تعذّر التراجع. حاول مرة أخرى.',
  );

  /// Edit item sheet title.
  String get editItemTitle => _t('Edit item', 'عدّل المادة');

  /// Save changes label.
  String get saveChanges => _t('Save changes', 'احفظ التعديلات');

  /// Snack after saving.
  String get savedSnack => _t('Saved.', 'تم الحفظ.');

  /// Update failure copy.
  String get updateFailed => _t(
    "We couldn't save that. Try again.",
    'عذرًا، تعذّر الحفظ. حاول مرة أخرى.',
  );

  /// Notes section label.
  String get notesLabel => _t('Notes', 'ملاحظات');

  /// Empty notes guidance.
  String get notesEmpty => _t(
    'No notes yet. Add the first insight you want to remember.',
    'لا ملاحظات بعد. أضف أول فكرة تريد تذكّرها.',
  );

  /// Add-note field hint.
  String get addNoteHint => _t('Add a note…', 'أضف ملاحظة…');

  /// Save-note button.
  String get saveNote => _t('Save note', 'احفظ الملاحظة');

  /// Note added snack.
  String get noteAddedSnack => _t('Note added.', 'تمت إضافة الملاحظة.');

  /// Note failure copy.
  String get noteFailed => _t(
    "We couldn't add that note. Try again.",
    'عذرًا، تعذّرت إضافة الملاحظة. حاول مرة أخرى.',
  );

  /// Notes load failure.
  String get notesLoadFailed => _t(
    "We couldn't load the notes.",
    'تعذّر تحميل الملاحظات.',
  );

  /// Experiments section label.
  String get experimentsTitle => _t('Experiments', 'التجارب');

  // ------------------------------------------------------ Convert sheet

  /// Convert sheet title.
  String get convertSheetTitle =>
      _t('Convert to action', 'حوّلها إلى خطوة عملية');

  /// Convert sheet caption naming the source resource.
  String convertSheetCaption(String itemTitle) => _t(
    'Choose how to turn “$itemTitle” into a concrete step.',
    'اختر كيف تريد أن تتحوّل «$itemTitle» إلى خطوة عملية.',
  );

  /// Conversion target label.
  String convertTargetLabel(ConvertTarget target) => switch (target) {
    ConvertTarget.sevenDayExperiment => _t('7-day experiment', 'تجربة 7 أيام'),
    ConvertTarget.microHabit => _t('Micro-habit', 'عادة يومية صغيرة'),
    ConvertTarget.clickUpTask => _t('ClickUp task', 'مهمة ClickUp'),
  };

  /// One-line explanation under each conversion target.
  String convertTargetDescription(ConvertTarget target) => switch (target) {
    ConvertTarget.sevenDayExperiment => _t(
      'Tracked as a 7-day experiment.',
      'نتتبّعها كتجربة لمدة 7 أيام.',
    ),
    ConvertTarget.microHabit => _t(
      'A small daily habit in Health & Habits.',
      'عادة يومية صغيرة في الصحة والعادات.',
    ),
    ConvertTarget.clickUpTask => _t(
      'A task in your private ClickUp list.',
      'مهمة في قائمة ClickUp الخاصة بك.',
    ),
  };

  /// Action title field label.
  String get actionTitleLabel => _t('Action title', 'عنوان الخطوة');

  /// Action title field hint.
  String get actionTitleHint => _t('What will you do?', 'ما الذي ستفعله؟');

  /// Validation when the action title is blank.
  String get actionTitleRequired => _t(
    'Add a short action title.',
    'أضف عنوانًا قصيرًا للخطوة.',
  );

  /// Optional note hint.
  String get convertNotesHint =>
      _t('Extra details (optional)', 'تفاصيل إضافية (اختياري)');

  /// Convert confirm label.
  String get convertConfirm => _t('Convert', 'حوّلها');

  /// Convert failure copy.
  String get convertFailed => _t(
    "We couldn't convert that. Check your connection and try again.",
    'عذرًا، تعذّر تحويلها. تحقّق من اتصالك وحاول مرة أخرى.',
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
  String get isbnHint =>
      _t('ISBN (type or scan)', 'ISBN (اكتبه أو امسح الباركود)');

  /// Scan barcode action.
  String get scanIsbn => _t('Scan barcode', 'امسح الباركود');

  /// Barcode reading fallback copy.
  String get scanFailed => _t(
    "Couldn't read that barcode. Try again.",
    'تعذّرت قراءة الباركود. أعد المحاولة أو أدخل الرقم يدويًا.',
  );

  /// URL field hint.
  String get urlHint => _t('Link (https://…)', 'الرابط (مثال: ‎https://…‎)');

  /// Title field label.
  String get titleLabel => _t('Title', 'العنوان');

  /// Title field hint.
  String get titleHint => _t('Title', 'العنوان (مطلوب)');

  /// Author field label.
  String get authorLabel => _t('Author (optional)', 'المؤلف (اختياري)');

  /// Author field hint.
  String get authorHint => _t('Author', 'المؤلف');

  /// ISBN field label.
  String get isbnLabel => _t('ISBN', 'ISBN');

  /// Link field label.
  String get urlLabel => _t('Link', 'الرابط');

  /// Topics field label.
  String get topicsLabel => _t('Topics (optional)', 'الموضوعات (اختياري)');

  /// Resource type selector caption.
  String get typeSectionLabel => _t('Type', 'النوع');

  /// Topics field hint.
  String get topicsHint => _t(
    'Topics, comma separated (optional)',
    'الموضوعات، مفصولة بفواصل (اختياري)',
  );

  /// Save intake label.
  String get saveItem => _t('Add to library', 'أضف إلى المكتبة');

  /// Intake failure copy.
  String get saveItemFailed => _t(
    "We couldn't add that. Check your connection and try again.",
    'عذرًا، تعذّرت الإضافة. تحقّق من اتصالك وحاول مرة أخرى.',
  );

  /// Intake validation copy when the required title is empty.
  String get titleRequired => _t(
    'Add a title so you can find it later.',
    'أضف عنوانًا لتجده لاحقًا.',
  );

  // ------------------------------------------------ Active Subscriptions

  /// Indexed included-courses badge.
  String includedCoursesBadge(int count) {
    if (count <= 0) return noIncludedCourses;
    if (!isArabic) {
      return count == 1 ? '1 course included' : '$count courses included';
    }
    final courses = _arCount(
      count,
      one: 'دورة واحدة',
      two: 'دورتين',
      few: 'دورات',
      many: 'دورة',
    );
    return 'يشمل $courses';
  }

  /// Badge when catalog research has not indexed courses yet.
  String get noIncludedCourses => _t(
    "No included courses yet — we're still looking.",
    'لم نضف الدورات المشمولة بعد — جارٍ البحث عنها',
  );

  /// Catalog indexing in progress.
  String get catalogPending =>
      _t('Indexing included courses…', 'نجهّز قائمة الدورات المشمولة…');

  /// Catalog load failure.
  String get catalogFailed => _t(
    "We couldn't load the included courses.",
    'تعذّر تحميل الدورات المشمولة.',
  );

  /// Catalog finished with no rows.
  String get catalogEmpty => _t(
    'No included courses found for this subscription.',
    'لم نعثر على دورات مشمولة لهذا الاشتراك.',
  );

  /// Included courses section title.
  String get includedCoursesTitle => _t('Included courses', 'الدورات المشمولة');

  /// Toggle label showing the included course count.
  String showCoursesAction(int count) =>
      _t('Included courses ($count)', 'الدورات المشمولة (${_ltr('$count')})');

  /// 30-day usage minutes line.
  String usageMinutes(String minutes) => _t(
    '$minutes min used in 30 days',
    'استخدمته ${_arMinutes(minutes)} خلال آخر 30 يومًا',
  );

  /// Semantics label for the 30-day usage meter.
  String usageMeterSemantics(String pct) => _t(
    '30-day usage $pct%',
    'نسبة الاستخدام خلال 30 يومًا: ${_ltr('$pct%')}',
  );

  /// Renewal date line with localized date.
  String renewsOn(DateTime? date) => date == null
      ? renewalUnknown
      : _t('Renews ${formatDate(date)}', 'يتجدّد في ${formatDate(date)}');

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

  /// Human billing cadence used inline in sentences.
  String cycleCadence(BillingCycle cycle) => switch (cycle) {
    BillingCycle.weekly => _t('weekly', 'أسبوعيًا'),
    BillingCycle.monthly => _t('monthly', 'شهريًا'),
    BillingCycle.quarterly => _t('quarterly', 'ربع سنوي'),
    BillingCycle.yearly => _t('yearly', 'سنويًا'),
  };

  /// Cost per cycle line.
  String costLine(String cost, String currency, BillingCycle cycle) =>
      '${amount(cost, currency)} · ${cycleCadence(cycle)}';

  /// Subscriptions tab empty title.
  String get subscriptionsEmptyTitle =>
      _t('Your subscriptions will appear here', 'ستظهر اشتراكاتك هنا');

  /// Subscriptions tab empty guidance.
  String get subscriptionsEmptyMessage => _t(
    'We detect them from your Finance transactions automatically, or you '
        'can register one manually now.',
    'نكتشفها من معاملاتك المالية تلقائيًا، أو سجّلها يدويًا الآن.',
  );

  /// Register-subscription CTA.
  String get registerSubscription =>
      _t('Register a subscription', 'سجّل اشتراكًا');

  /// Register sheet title.
  String get registerSheetTitle =>
      _t('Register a subscription', 'سجّل اشتراكًا');

  /// Edit subscription sheet title.
  String get editSubscriptionTitle => _t('Edit subscription', 'عدّل الاشتراك');

  /// Platform name field label.
  String get providerLabel => _t('Platform', 'المنصة');

  /// Provider name hint.
  String get providerHint =>
      _t('Platform name (e.g. Coursera)', 'اسم المنصة (مثل Coursera)');

  /// Cost field label.
  String get costLabel => _t('Cost', 'التكلفة');

  /// Currency field label.
  String get currencyLabel => _t('Currency', 'العملة');

  /// Billing cycle selector caption.
  String get billingCycleLabel => _t('Billing cycle', 'معدّل الفوترة');

  /// Cost hint.
  String get costHint => _t(
    'Cost per cycle (e.g. 299.00)',
    'التكلفة (مثال: 299.00)',
  );

  /// Currency hint.
  String get currencyHint => _t('Currency (EGP)', 'العملة (مثل جنيه مصري EGP)');

  /// Renewal date hint.
  String get nextRenewalHint => _t(
    'Next renewal date (optional)',
    'تاريخ التجديد القادم (اختياري)',
  );

  /// Date picker button label.
  String get pickDate => _t('Pick a date', 'اختر التاريخ');

  /// Clear-date action.
  String get clearDate => _t('Clear date', 'مسح التاريخ');

  /// Register confirm label.
  String get registerConfirm => _t('Register', 'سجّل الاشتراك');

  /// Validation when the provider name is missing.
  String get providerRequired => _t('Add a platform name.', 'أضف اسم المنصة.');

  /// Validation when the cost is missing or malformed.
  String get costInvalid => _t(
    'Enter a valid cost (e.g. 299.00).',
    'أدخل تكلفة صحيحة (مثال: 299.00).',
  );

  /// Register failure copy.
  String get registerFailed => _t(
    "We couldn't register that. Check your connection and try again.",
    'عذرًا، تعذّر تسجيل الاشتراك. تحقّق من اتصالك وحاول مرة أخرى.',
  );

  /// Mark-as-cancelled action (never claims the app cancels).
  String get markCancelledAction => _t('Mark as cancelled', 'سجّله كملغى');

  /// Confirm title before marking a subscription cancelled.
  String cancelSubscriptionConfirmTitle(String platform) => _t(
    'Mark $platform as cancelled?',
    'هل تريد وسم اشتراك $platform كملغى؟',
  );

  /// Confirm body for cancelling a subscription.
  String get cancelSubscriptionConfirmMessage => _t(
    'This only updates your library after you cancel with the provider.',
    'هذا يحدّث مكتبتك فقط بعد أن تلغي الاشتراك مع المنصة نفسها.',
  );

  /// Confirm action for marking cancelled.
  String get cancelSubscriptionConfirmAction =>
      _t('Mark as cancelled', 'وسمه كملغى');

  /// Subscription update failure copy.
  String get subscriptionUpdateFailed => _t(
    "We couldn't save that subscription. Try again.",
    'عذرًا، تعذّر حفظ الاشتراك. حاول مرة أخرى.',
  );

  /// Subscription updated snack.
  String get subscriptionUpdatedSnack =>
      _t('Subscription updated.', 'تم تحديث الاشتراك.');

  /// Cancelled badge.
  String get cancelledBadge => _t('Cancelled', 'ملغى');

  /// Sync-from-Finance action.
  String get syncAction => _t('Sync from Finance', 'مزامنة من المالية');

  /// Syncing progress label.
  String get syncing => _t('Syncing…', 'جارٍ المزامنة…');

  /// Finance sync success line.
  String syncSuccess(int detected, int created) => _t(
    'Finance checked — $detected detected, $created new.',
    'راجعنا معاملاتك المالية: ${_ltr('$detected')} مرصودة، '
        'و${_ltr('$created')} جديدة.',
  );

  /// Finance sync failure line.
  String get syncFailed => _t(
    "We couldn't sync with Finance. Try again.",
    'عذرًا، تعذّرت المزامنة مع المالية. حاول مرة أخرى.',
  );

  /// Last synced timestamp label.
  String lastSyncedLabel(String date) =>
      _t('Last synced $date', 'آخر مزامنة: $date');

  /// Add one included course to the shelf.
  String get addCourseToLibrary => _t('Add to library', 'أضف إلى المكتبة');

  /// Course added snack.
  String get courseAddedSnack => _t(
    'Course added to your Owned shelf.',
    'تمت إضافة الدورة إلى مكتبتك.',
  );

  /// Course add failure copy.
  String get addCourseFailed => _t(
    "Couldn't add the course. Try again.",
    'عذرًا، تعذّرت إضافة الدورة. حاول مرة أخرى.',
  );

  /// Course duration label.
  String durationLabel(int minutes) =>
      _t('$minutes min', '${_ltr('$minutes')} دقيقة');

  // ------------------------------------------------- Renewal audit card

  /// Audit card prompt line with Arabic day plurals.
  String auditRenews(
    String platform,
    int days,
    String cost,
    String currency,
  ) {
    final money = amount(cost, currency);
    if (isArabic) {
      if (days <= 0) {
        return 'يتجدّد اشتراكك في $platform اليوم ($money).';
      }
      if (days == 1) {
        return 'يتجدّد اشتراكك في $platform غدًا ($money).';
      }
      if (days == 2) {
        return 'يتجدّد اشتراكك في $platform خلال يومين ($money).';
      }
      if (days <= 10) {
        return 'يتجدّد اشتراكك في $platform خلال ${_ltr('$days')} أيام '
            '($money).';
      }
      return 'يتجدّد اشتراكك في $platform خلال ${_ltr('$days')} يومًا '
          '($money).';
    }
    if (days <= 0) {
      return 'Your $platform subscription renews today ($money).';
    }
    if (days == 1) {
      return 'Your $platform subscription renews in 1 day ($money).';
    }
    return 'Your $platform subscription renews in $days days ($money).';
  }

  /// Audit card usage line (real 30-day window, not "this month").
  String auditLogged(String minutes) => _t(
    'Used $minutes min in the last 30 days.',
    'استخدمته ${_arMinutes(minutes)} خلال آخر 30 يومًا.',
  );

  /// Audit card primary action.
  String get queueIncludedCourse =>
      _t('Queue included course', 'أضف أول دورة مشمولة إلى مكتبتك');

  /// Truthful annual-savings line (no false "Cancel" button).
  String savingsLine(String annual, String currency) => _t(
    'Cancelling saves you ${amount(annual, currency)} a year.',
    'إلغاء الاشتراك يوفّر لك ${amount(annual, currency)} سنويًا.',
  );

  /// Guidance-only cancel action label.
  String get howToCancel => _t('How to cancel', 'كيف تلغي الاشتراك');

  /// Queue action failure copy.
  String get queueFailed => _t(
    "Couldn't queue the course. Try again.",
    'عذرًا، تعذّرت إضافة الدورة. حاول مرة أخرى.',
  );

  /// Queue action success copy.
  String get queueSuccess => _t(
    'Included course added to your Owned shelf.',
    'تمت إضافة الدورة إلى مكتبتك.',
  );

  /// Cancel guidance sheet title.
  String cancelSheetTitle(String platform) =>
      _t('How to cancel $platform', 'كيف تلغي اشتراك $platform');

  /// Cancel guidance sheet body.
  String cancelSheetBody(String platform, String annual, String currency) => _t(
    'To cancel, open the $platform app or website. Cancelling saves you '
        '${amount(annual, currency)} a year.',
    'لإلغاء الاشتراك، افتح تطبيق $platform أو موقعه الإلكتروني. '
        'إلغاؤه يوفّر لك ${amount(annual, currency)} سنويًا.',
  );

  // ------------------------------------------------------- Value Search

  /// Idle guidance under the search field.
  String get valueSearchHint => _t(
    'What do you need to learn or buy? We check what you own and already pay '
        'for first.',
    'ما الذي تريد تعلّمه أو شراءه؟ نبحث أولًا فيما تملكه وما تشترك فيه بالفعل.',
  );

  /// Plain-language explanation of the owned → subscriptions → web waterfall.
  String get waterfallExplanation => _t(
    'We check your library first, then your subscriptions, then free web '
        'options — and only then paid options.',
    'نبدأ بمكتبتك، ثم اشتراكاتك، ثم الخيارات المجانية على الويب، ولا نقترح '
        'خيارًا مدفوعًا إلا في النهاية.',
  );

  /// The four waterfall steps in order.
  List<String> get waterfallSteps => isArabic
      ? const [
          'مكتبتك',
          'اشتراكاتك النشطة',
          'الخيارات المجانية على الويب',
          'أفضل خيار مدفوع القيمة',
        ]
      : const [
          'Your owned library',
          'Your active subscriptions',
          'Free options on the web',
          'Best-value paid option',
        ];

  /// Search field hint.
  String get searchFieldHint =>
      _t('e.g. persuasion, pricing, chess', 'مثال: الإقناع، التسعير، الشطرنج');

  /// Search action tooltip.
  String get searchAction => _t('Search', 'ابحث');

  /// Searching face copy.
  String get searching => _t(
    'Searching your library, subscriptions, and the web…',
    'نبحث في مكتبتك واشتراكاتك وخيارات الويب…',
  );

  /// Staged progress lines for the searching face.
  List<String> get searchStages => isArabic
      ? const [
          'نتحقّق مما تملكه…',
          'نتحقّق من اشتراكاتك…',
          'نبحث عن خيارات مجانية…',
          'نقارن الخيارات المدفوعة…',
        ]
      : const [
          'Checking what you own…',
          'Checking your subscriptions…',
          'Searching free options…',
          'Comparing paid options…',
        ];

  /// Example queries label.
  String get examplesLabel => _t('Try', 'جرّب');

  /// Example query chips.
  List<String> get exampleQueries => isArabic
      ? const ['الإقناع', 'التسعير', 'الشطرنج']
      : const ['persuasion', 'pricing', 'chess'];

  /// Value search error title (generic fallback).
  String get valueErrorTitle =>
      _t("We couldn't finish that search.", 'تعذّر إكمال البحث');

  /// Error title classified by failure kind.
  String searchErrorTitle(KnowledgeFailureKind kind) => switch (kind) {
    KnowledgeFailureKind.searchUnavailable => _t(
      'Search is unavailable right now.',
      'البحث غير متاح حاليًا.',
    ),
    KnowledgeFailureKind.offline => _t("You're offline.", 'أنت غير متصل.'),
    KnowledgeFailureKind.quota => _t(
      "You've reached today's search limit.",
      'وصلت إلى حدّ البحث اليومي.',
    ),
    KnowledgeFailureKind.validation => _t(
      'That search is too long.',
      'عبارة البحث طويلة جدًا.',
    ),
    KnowledgeFailureKind.server || KnowledgeFailureKind.unexpected => _t(
      "We couldn't finish that search.",
      'تعذّر إكمال البحث',
    ),
  };

  /// Error message classified by failure kind.
  String searchErrorMessage(KnowledgeFailureKind kind) => switch (kind) {
    KnowledgeFailureKind.searchUnavailable => _t(
      'The web search service is temporarily down. Your library and '
          'subscriptions still work — try again later.',
      'خدمة البحث على الويب متعطّلة مؤقتًا. مكتبتك واشتراكاتك تعملان '
          'كالمعتاد — حاول لاحقًا.',
    ),
    KnowledgeFailureKind.offline => _t(
      'Reconnect, then try the search again.',
      'اتصل بالإنترنت ثم أعد البحث.',
    ),
    KnowledgeFailureKind.quota => _t(
      'Try again tomorrow, or check your library directly.',
      'حاول غدًا، أو تصفّح مكتبتك مباشرة.',
    ),
    KnowledgeFailureKind.validation => _t(
      'Shorten it to 200 characters or fewer.',
      'اختصره إلى 200 حرف أو أقل.',
    ),
    KnowledgeFailureKind.server || KnowledgeFailureKind.unexpected => _t(
      'Check your connection and try again.',
      'تحقّق من اتصالك ثم أعد المحاولة.',
    ),
  };

  /// No-results title naming the query.
  String noResultsTitle(String query) => _t(
    'Nothing matched “$query” yet.',
    'لم نعثر على نتيجة لـ«$query» بعد.',
  );

  /// No-results guidance.
  String get noResultsMessage => _t(
    "Try a broader topic like 'pricing'.",
    'جرّب موضوعًا أوسع مثل «التسعير».',
  );

  /// Notice when web providers were degraded.
  String get searchDegradedNotice => _t(
    'Web results are limited right now — showing what we could check.',
    'نتائج الويب محدودة حاليًا — نعرض ما تمكّنا من التحقق منه.',
  );

  /// ROI card title.
  String get roiCardTitle => _t('Value-first result', 'أفضل طريق متاح لك');

  /// Tier short label.
  String tierShort(KnowledgeTier tier) => switch (tier) {
    KnowledgeTier.tier1Owned => _t('what you already own', 'ما تملكه بالفعل'),
    KnowledgeTier.tier2ActiveSubscription => _t(
      'included in your subscriptions',
      'ضمن اشتراكاتك',
    ),
    KnowledgeTier.tier3FreeAlternatives => _t(
      'best free alternative',
      'أفضل بديل مجاني',
    ),
    KnowledgeTier.tier4CheapestPaid => _t(
      'best-value paid option',
      'أفضل خيار مدفوع القيمة',
    ),
  };

  /// Resolved-tier headline.
  String roiResolved(KnowledgeTier? tier) => tier == null
      ? _t('Resolved', 'جاهز')
      : _t('Start here — ${tierShort(tier)}', 'ابدأ هنا — ${tierShort(tier)}');

  /// Tier 1 section title.
  String get tier1Title => _t('Owned', 'في مكتبتك');

  /// Tier 2 section title.
  String get tier2Title =>
      _t('Included in your subscriptions', 'ضمن اشتراكاتك');

  /// Tier 3 section title.
  String get tier3Title => _t('Best free alternative', 'أفضل بديل مجاني');

  /// Tier 4 section title.
  String get tier4Title => _t('Best paid option', 'أفضل خيار مدفوع');

  /// Tier 2 hit line with the already-paid cost.
  String tier2HitLine(String provider, String cost, String currency) => _t(
    'Included in $provider (you already pay ${amount(cost, currency)})',
    'متاح ضمن اشتراكك في $provider (تدفع بالفعل ${amount(cost, currency)})',
  );

  /// Paid option price line when indexed.
  String paidPriceLine(String price) => _t('Price: $price', 'السعر: $price');

  /// Module 4 remaining budget indicator.
  String budgetRemaining(String remaining, String currency) => _t(
    'Self-Growth budget remaining: ${amount(remaining, currency)}',
    'المتبقي من ميزانية التطوير الذاتي: ${amount(remaining, currency)}',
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

  /// Copy a result/course link to the clipboard (no in-app browser).
  String get copyLink => _t('Copy link', 'انسخ الرابط');

  /// Link copied snack.
  String get linkCopied => _t('Link copied.', 'تم نسخ الرابط.');

  /// Add a result/course to the owned shelf.
  String get addToLibrary => _t('Add to library', 'أضف إلى مكتبتك');

  /// Add to shelf failure copy.
  String get addToLibraryFailed => _t(
    "Couldn't add that to your library. Try again.",
    'عذرًا، تعذّرت الإضافة إلى مكتبتك. حاول مرة أخرى.',
  );

  /// Added to shelf snack.
  String get addedToLibrarySnack =>
      _t('Added to your library.', 'تمت إضافة المادة إلى مكتبتك.');

  /// Shown when a candidate has no link.
  String get noLinkAvailable => _t('No link available', 'لا يوجد رابط متاح');
}
