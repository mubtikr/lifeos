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

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/features/knowledge/data/knowledge_gateway.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Knowledge Library copy in both supported languages.
class KnowledgeStrings {
  const KnowledgeStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory KnowledgeStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return KnowledgeStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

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
  String get title => _l10n.knowledgeCopy1;

  /// Sub-tab label.
  String tabLabel(KnowledgeTab tab) => switch (tab) {
    KnowledgeTab.owned => _l10n.knowledgeCopy2,
    KnowledgeTab.activeSubscriptions => _l10n.knowledgeCopy3,
    KnowledgeTab.valueSearch => _l10n.knowledgeCopy4,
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
  String get refreshTooltip => _l10n.knowledgeCopy5;

  /// Global "Search & compare" shortcut label.
  String get searchAndCompare => _l10n.knowledgeCopy6;

  /// Loading face guidance.
  String get loading => _l10n.knowledgeCopy7;

  /// Offline/Cached indicator copy (Chapter 5 §6.1 exact copy).
  String get offlineBanner => _l10n.knowledgeCopy8;

  /// Error face title.
  String get errorTitle => _l10n.knowledgeCopy9;

  /// Error face guidance.
  String get errorMessage => _l10n.knowledgeCopy10;

  /// Shared calm retry label.
  String get retry => _l10n.knowledgeCopy11;

  /// Shared cancel label.
  String get cancel => _l10n.knowledgeCopy12;

  /// Shared close label.
  String get close => _l10n.knowledgeCopy13;

  /// Shared undo label.
  String get undo => _l10n.knowledgeCopy14;

  // ------------------------------------------------------------ Owned tab

  /// Add an owned resource (empty CTA and header action).
  String get addItem => _l10n.knowledgeCopy15;

  /// Owned tab empty title.
  String get ownedEmptyTitle => _l10n.knowledgeCopy16;

  /// Owned tab empty guidance.
  String get ownedEmptyMessage => _l10n.knowledgeCopy17;

  /// Resource type label.
  String itemTypeLabel(KnowledgeItemType type) => switch (type) {
    KnowledgeItemType.book => _l10n.knowledgeCopy18,
    KnowledgeItemType.course => _l10n.knowledgeCopy19,
    KnowledgeItemType.playlist => _l10n.knowledgeCopy20,
    KnowledgeItemType.article => _l10n.knowledgeCopy21,
    KnowledgeItemType.skill => _l10n.knowledgeCopy22,
  };

  /// Completion percentage line.
  String progressLabel(String pct) =>
      _l10n.knowledgeCopy23(isArabic ? (_ltr('$pct%')) : pct);

  /// Goal Relevance Score line.
  String relevanceLabel(String pct) =>
      _l10n.knowledgeCopy24(isArabic ? (_ltr('$pct%')) : pct);

  /// Shown before the backend scores an item.
  String get relevanceUnscored => _l10n.knowledgeCopy25;

  /// One-tap convert action.
  String get convertAction => _l10n.knowledgeCopy26;

  /// Experiment status line on an owned card.
  String experimentLabel(KnowledgeExperimentView experiment) =>
      switch (experiment.target) {
        ConvertTarget.sevenDayExperiment => _l10n.knowledgeCopy27,
        ConvertTarget.microHabit => _l10n.knowledgeCopy28,
        ConvertTarget.clickUpTask => _l10n.knowledgeCopy29,
        null => _l10n.knowledgeCopy30,
      };

  /// Library search field hint.
  String get librarySearchHint => _l10n.knowledgeCopy31;

  /// Clear-search tooltip.
  String get clearSearch => _l10n.knowledgeCopy32;

  /// All-types filter chip.
  String get filterAll => _l10n.knowledgeCopy33;

  /// Type filter group label.
  String get filterLabel => _l10n.knowledgeCopy34;

  /// Sort menu label.
  String get sortLabel => _l10n.knowledgeCopy35;

  /// Sort option label.
  String sortOption(KnowledgeSort sort) => switch (sort) {
    KnowledgeSort.relevance => _l10n.knowledgeCopy36,
    KnowledgeSort.progress => _l10n.knowledgeCopy37,
    KnowledgeSort.updated => _l10n.knowledgeCopy38,
    KnowledgeSort.title => _l10n.knowledgeCopy39,
  };

  /// Shown when search/filter leaves the shelf empty.
  String get noMatchesTitle => _l10n.knowledgeCopy40;

  /// No-matches guidance.
  String get noMatchesMessage => _l10n.knowledgeCopy41;

  /// Clear-filters button.
  String get clearFilters => _l10n.knowledgeCopy42;

  /// Open item details action.
  String get openDetails => _l10n.knowledgeCopy43;

  /// Item details sheet/panel title.
  String get detailsTitle => _l10n.knowledgeCopy44;

  /// Edit action.
  String get editAction => _l10n.knowledgeCopy45;

  /// Delete action.
  String get deleteAction => _l10n.knowledgeCopy46;

  /// Item overflow menu tooltip.
  String get itemMenuTooltip => _l10n.knowledgeCopy47;

  /// Decrease progress accessibility label.
  String get decreaseProgress => _l10n.knowledgeCopy48;

  /// Increase progress accessibility label.
  String get increaseProgress => _l10n.knowledgeCopy49;

  /// Progress update failure.
  String get progressUpdateFailed => _l10n.knowledgeCopy50;

  /// Delete confirmation title.
  String deleteConfirmTitle(String title) => _l10n.knowledgeCopy51(title);

  /// Delete confirmation body.
  String get deleteConfirmMessage => _l10n.knowledgeCopy52;

  /// Snack after a delete.
  String get deletedSnack => _l10n.knowledgeCopy53;

  /// Delete failure copy.
  String get deleteFailed => _l10n.knowledgeCopy54;

  /// Undo failure copy.
  String get undoFailed => _l10n.knowledgeCopy55;

  /// Edit item sheet title.
  String get editItemTitle => _l10n.knowledgeCopy56;

  /// Save changes label.
  String get saveChanges => _l10n.knowledgeCopy57;

  /// Snack after saving.
  String get savedSnack => _l10n.knowledgeCopy58;

  /// Update failure copy.
  String get updateFailed => _l10n.knowledgeCopy59;

  /// Notes section label.
  String get notesLabel => _l10n.knowledgeCopy60;

  /// Empty notes guidance.
  String get notesEmpty => _l10n.knowledgeCopy61;

  /// Add-note field hint.
  String get addNoteHint => _l10n.knowledgeCopy62;

  /// Save-note button.
  String get saveNote => _l10n.knowledgeCopy63;

  /// Note added snack.
  String get noteAddedSnack => _l10n.knowledgeCopy64;

  /// Note failure copy.
  String get noteFailed => _l10n.knowledgeCopy65;

  /// Notes load failure.
  String get notesLoadFailed => _l10n.knowledgeCopy66;

  /// Experiments section label.
  String get experimentsTitle => _l10n.knowledgeCopy67;

  // ------------------------------------------------------ Convert sheet

  /// Convert sheet title.
  String get convertSheetTitle => _l10n.knowledgeCopy26;

  /// Convert sheet caption naming the source resource.
  String convertSheetCaption(String itemTitle) =>
      _l10n.knowledgeCopy68(itemTitle);

  /// Conversion target label.
  String convertTargetLabel(ConvertTarget target) => switch (target) {
    ConvertTarget.sevenDayExperiment => _l10n.knowledgeCopy69,
    ConvertTarget.microHabit => _l10n.knowledgeCopy70,
    ConvertTarget.clickUpTask => _l10n.knowledgeCopy71,
  };

  /// One-line explanation under each conversion target.
  String convertTargetDescription(ConvertTarget target) => switch (target) {
    ConvertTarget.sevenDayExperiment => _l10n.knowledgeCopy72,
    ConvertTarget.microHabit => _l10n.knowledgeCopy73,
    ConvertTarget.clickUpTask => _l10n.knowledgeCopy74,
  };

  /// Action title field label.
  String get actionTitleLabel => _l10n.knowledgeCopy75;

  /// Action title field hint.
  String get actionTitleHint => _l10n.knowledgeCopy76;

  /// Validation when the action title is blank.
  String get actionTitleRequired => _l10n.knowledgeCopy77;

  /// Optional note hint.
  String get convertNotesHint => _l10n.knowledgeCopy78;

  /// Convert confirm label.
  String get convertConfirm => _l10n.knowledgeCopy79;

  /// Convert failure copy.
  String get convertFailed => _l10n.knowledgeCopy80;

  // ------------------------------------------------------- Intake sheet

  /// Intake sheet title.
  String get intakeSheetTitle => _l10n.knowledgeCopy81;

  /// Intake mode label.
  String get intakeIsbn => _l10n.knowledgeCopy82;

  /// Intake mode label.
  String get intakeUrl => _l10n.knowledgeCopy83;

  /// Intake mode label.
  String get intakeManual => _l10n.knowledgeCopy84;

  /// ISBN field hint.
  String get isbnHint => _l10n.knowledgeCopy85;

  /// Scan barcode action.
  String get scanIsbn => _l10n.knowledgeCopy86;

  /// Barcode reading fallback copy.
  String get scanFailed => _l10n.knowledgeCopy87;

  /// URL field hint.
  String get urlHint => _l10n.knowledgeCopy88;

  /// Title field label.
  String get titleLabel => _l10n.knowledgeCopy89;

  /// Title field hint.
  String get titleHint => _l10n.knowledgeCopy90;

  /// Author field label.
  String get authorLabel => _l10n.knowledgeCopy91;

  /// Author field hint.
  String get authorHint => _l10n.knowledgeCopy92;

  /// ISBN field label.
  String get isbnLabel => _l10n.knowledgeCopy82;

  /// Link field label.
  String get urlLabel => _l10n.knowledgeCopy93;

  /// Topics field label.
  String get topicsLabel => _l10n.knowledgeCopy94;

  /// Resource type selector caption.
  String get typeSectionLabel => _l10n.knowledgeCopy95;

  /// Topics field hint.
  String get topicsHint => _l10n.knowledgeCopy96;

  /// Save intake label.
  String get saveItem => _l10n.knowledgeCopy97;

  /// Intake failure copy.
  String get saveItemFailed => _l10n.knowledgeCopy98;

  /// Intake validation copy when the required title is empty.
  String get titleRequired => _l10n.knowledgeCopy99;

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
  String get noIncludedCourses => _l10n.knowledgeCopy100;

  /// Catalog indexing in progress.
  String get catalogPending => _l10n.knowledgeCopy101;

  /// Catalog load failure.
  String get catalogFailed => _l10n.knowledgeCopy102;

  /// Catalog finished with no rows.
  String get catalogEmpty => _l10n.knowledgeCopy103;

  /// Included courses section title.
  String get includedCoursesTitle => _l10n.knowledgeCopy104;

  /// Toggle label showing the included course count.
  String showCoursesAction(int count) => _l10n.knowledgeCopy105(
    (isArabic ? (_ltr('$count')) : count).toString(),
  );

  /// 30-day usage minutes line.
  String usageMinutes(String minutes) => _l10n.knowledgeCopy106(
    isArabic ? (_arMinutes(minutes)) : minutes,
  );

  /// Semantics label for the 30-day usage meter.
  String usageMeterSemantics(String pct) =>
      _l10n.knowledgeCopy107(isArabic ? (_ltr('$pct%')) : pct);

  /// Renewal date line with localized date.
  String renewsOn(DateTime? date) =>
      date == null ? renewalUnknown : _l10n.knowledgeCopy108(formatDate(date));

  /// Missing renewal date copy.
  String get renewalUnknown => _l10n.knowledgeCopy109;

  /// Billing cycle label.
  String cycleLabel(BillingCycle cycle) => switch (cycle) {
    BillingCycle.weekly => _l10n.knowledgeCopy110,
    BillingCycle.monthly => _l10n.knowledgeCopy111,
    BillingCycle.quarterly => _l10n.knowledgeCopy112,
    BillingCycle.yearly => _l10n.knowledgeCopy113,
  };

  /// Human billing cadence used inline in sentences.
  String cycleCadence(BillingCycle cycle) => switch (cycle) {
    BillingCycle.weekly => _l10n.knowledgeCopy114,
    BillingCycle.monthly => _l10n.knowledgeCopy115,
    BillingCycle.quarterly => _l10n.knowledgeCopy112,
    BillingCycle.yearly => _l10n.knowledgeCopy116,
  };

  /// Cost per cycle line.
  String costLine(String cost, String currency, BillingCycle cycle) =>
      '${amount(cost, currency)} · ${cycleCadence(cycle)}';

  /// Subscriptions tab empty title.
  String get subscriptionsEmptyTitle => _l10n.knowledgeCopy117;

  /// Subscriptions tab empty guidance.
  String get subscriptionsEmptyMessage => _l10n.knowledgeCopy118;

  /// Register-subscription CTA.
  String get registerSubscription => _l10n.knowledgeCopy119;

  /// Register sheet title.
  String get registerSheetTitle => _l10n.knowledgeCopy119;

  /// Edit subscription sheet title.
  String get editSubscriptionTitle => _l10n.knowledgeCopy120;

  /// Platform name field label.
  String get providerLabel => _l10n.knowledgeCopy121;

  /// Provider name hint.
  String get providerHint => _l10n.knowledgeCopy122;

  /// Cost field label.
  String get costLabel => _l10n.knowledgeCopy123;

  /// Currency field label.
  String get currencyLabel => _l10n.knowledgeCopy124;

  /// Billing cycle selector caption.
  String get billingCycleLabel => _l10n.knowledgeCopy125;

  /// Cost hint.
  String get costHint => _l10n.knowledgeCopy126;

  /// Currency hint.
  String get currencyHint => _l10n.knowledgeCopy127;

  /// Renewal date hint.
  String get nextRenewalHint => _l10n.knowledgeCopy128;

  /// Date picker button label.
  String get pickDate => _l10n.knowledgeCopy129;

  /// Clear-date action.
  String get clearDate => _l10n.knowledgeCopy130;

  /// Register confirm label.
  String get registerConfirm => _l10n.knowledgeCopy131;

  /// Validation when the provider name is missing.
  String get providerRequired => _l10n.knowledgeCopy132;

  /// Validation when the cost is missing or malformed.
  String get costInvalid => _l10n.knowledgeCopy133;

  /// Register failure copy.
  String get registerFailed => _l10n.knowledgeCopy134;

  /// Mark-as-cancelled action (never claims the app cancels).
  String get markCancelledAction => _l10n.knowledgeCopy135;

  /// Confirm title before marking a subscription cancelled.
  String cancelSubscriptionConfirmTitle(String platform) =>
      _l10n.knowledgeCopy136(platform);

  /// Confirm body for cancelling a subscription.
  String get cancelSubscriptionConfirmMessage => _l10n.knowledgeCopy137;

  /// Confirm action for marking cancelled.
  String get cancelSubscriptionConfirmAction => _l10n.knowledgeCopy138;

  /// Subscription update failure copy.
  String get subscriptionUpdateFailed => _l10n.knowledgeCopy139;

  /// Subscription updated snack.
  String get subscriptionUpdatedSnack => _l10n.knowledgeCopy140;

  /// Cancelled badge.
  String get cancelledBadge => _l10n.knowledgeCopy141;

  /// Sync-from-Finance action.
  String get syncAction => _l10n.knowledgeCopy142;

  /// Syncing progress label.
  String get syncing => _l10n.knowledgeCopy143;

  /// Finance sync success line.
  String syncSuccess(int detected, int created) => _l10n.knowledgeCopy144(
    (isArabic ? (_ltr('$detected')) : detected).toString(),
    (isArabic ? (_ltr('$created')) : created).toString(),
  );

  /// Finance sync failure line.
  String get syncFailed => _l10n.knowledgeCopy145;

  /// Last synced timestamp label.
  String lastSyncedLabel(String date) => _l10n.knowledgeCopy146(date);

  /// Add one included course to the shelf.
  String get addCourseToLibrary => _l10n.knowledgeCopy97;

  /// Course added snack.
  String get courseAddedSnack => _l10n.knowledgeCopy147;

  /// Course add failure copy.
  String get addCourseFailed => _l10n.knowledgeCopy148;

  /// Course duration label.
  String durationLabel(int minutes) => _l10n.knowledgeCopy149(
    (isArabic ? (_ltr('$minutes')) : minutes).toString(),
  );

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
  String auditLogged(String minutes) => _l10n.knowledgeCopy150(
    isArabic ? (_arMinutes(minutes)) : minutes,
  );

  /// Audit card primary action.
  String get queueIncludedCourse => _l10n.knowledgeCopy151;

  /// Truthful annual-savings line (no false "Cancel" button).
  String savingsLine(String annual, String currency) =>
      _l10n.knowledgeCopy152(amount(annual, currency));

  /// Guidance-only cancel action label.
  String get howToCancel => _l10n.knowledgeCopy153;

  /// Queue action failure copy.
  String get queueFailed => _l10n.knowledgeCopy154;

  /// Queue action success copy.
  String get queueSuccess => _l10n.knowledgeCopy155;

  /// Cancel guidance sheet title.
  String cancelSheetTitle(String platform) => _l10n.knowledgeCopy156(platform);

  /// Cancel guidance sheet body.
  String cancelSheetBody(String platform, String annual, String currency) =>
      _l10n.knowledgeCopy157(
        platform,
        amount(annual, currency),
      );

  // ------------------------------------------------------- Value Search

  /// Idle guidance under the search field.
  String get valueSearchHint => _l10n.knowledgeCopy158;

  /// Plain-language explanation of the owned → subscriptions → web waterfall.
  String get waterfallExplanation => _l10n.knowledgeCopy159;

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
  String get searchFieldHint => _l10n.knowledgeCopy160;

  /// Search action tooltip.
  String get searchAction => _l10n.knowledgeCopy161;

  /// Searching face copy.
  String get searching => _l10n.knowledgeCopy162;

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
  String get examplesLabel => _l10n.knowledgeCopy163;

  /// Example query chips.
  List<String> get exampleQueries => isArabic
      ? const ['الإقناع', 'التسعير', 'الشطرنج']
      : const ['persuasion', 'pricing', 'chess'];

  /// Value search error title (generic fallback).
  String get valueErrorTitle => _l10n.knowledgeCopy164;

  /// Error title classified by failure kind.
  String searchErrorTitle(KnowledgeFailureKind kind) => switch (kind) {
    KnowledgeFailureKind.searchUnavailable => _l10n.knowledgeCopy165,
    KnowledgeFailureKind.offline => _l10n.knowledgeCopy166,
    KnowledgeFailureKind.quota => _l10n.knowledgeCopy167,
    KnowledgeFailureKind.validation => _l10n.knowledgeCopy168,
    KnowledgeFailureKind.server ||
    KnowledgeFailureKind.unexpected => _l10n.knowledgeCopy164,
  };

  /// Error message classified by failure kind.
  String searchErrorMessage(KnowledgeFailureKind kind) => switch (kind) {
    KnowledgeFailureKind.searchUnavailable => _l10n.knowledgeCopy169,
    KnowledgeFailureKind.offline => _l10n.knowledgeCopy170,
    KnowledgeFailureKind.quota => _l10n.knowledgeCopy171,
    KnowledgeFailureKind.validation => _l10n.knowledgeCopy172,
    KnowledgeFailureKind.server ||
    KnowledgeFailureKind.unexpected => _l10n.knowledgeCopy10,
  };

  /// No-results title naming the query.
  String noResultsTitle(String query) => _l10n.knowledgeCopy173(query);

  /// No-results guidance.
  String get noResultsMessage => _l10n.knowledgeCopy174;

  /// Notice when web providers were degraded.
  String get searchDegradedNotice => _l10n.knowledgeCopy175;

  /// ROI card title.
  String get roiCardTitle => _l10n.knowledgeCopy176;

  /// Tier short label.
  String tierShort(KnowledgeTier tier) => switch (tier) {
    KnowledgeTier.tier1Owned => _l10n.knowledgeCopy177,
    KnowledgeTier.tier2ActiveSubscription => _l10n.knowledgeCopy178,
    KnowledgeTier.tier3FreeAlternatives => _l10n.knowledgeCopy179,
    KnowledgeTier.tier4CheapestPaid => _l10n.knowledgeCopy180,
  };

  /// Resolved-tier headline.
  String roiResolved(KnowledgeTier? tier) => tier == null
      ? _l10n.knowledgeCopy181
      : _l10n.knowledgeCopy182(tierShort(tier));

  /// Tier 1 section title.
  String get tier1Title => _l10n.knowledgeCopy183;

  /// Tier 2 section title.
  String get tier2Title => _l10n.knowledgeCopy184;

  /// Tier 3 section title.
  String get tier3Title => _l10n.knowledgeCopy185;

  /// Tier 4 section title.
  String get tier4Title => _l10n.knowledgeCopy186;

  /// Tier 2 hit line with the already-paid cost.
  String tier2HitLine(String provider, String cost, String currency) =>
      _l10n.knowledgeCopy187(
        provider,
        amount(cost, currency),
      );

  /// Paid option price line when indexed.
  String paidPriceLine(String price) => _l10n.knowledgeCopy188(price);

  /// Module 4 remaining budget indicator.
  String budgetRemaining(String remaining, String currency) =>
      _l10n.knowledgeCopy189(amount(remaining, currency));

  /// Budget verdict in favor.
  String get budgetWithin => _l10n.knowledgeCopy190;

  /// Budget verdict over.
  String get budgetExceeded => _l10n.knowledgeCopy191;

  /// Shown when Tiers 1–3 already resolve the need.
  String get noPurchaseNeeded => _l10n.knowledgeCopy192;

  /// Copy a result/course link to the clipboard (no in-app browser).
  String get copyLink => _l10n.knowledgeCopy193;

  /// Link copied snack.
  String get linkCopied => _l10n.knowledgeCopy194;

  /// Add a result/course to the owned shelf.
  String get addToLibrary => _l10n.knowledgeCopy195;

  /// Add to shelf failure copy.
  String get addToLibraryFailed => _l10n.knowledgeCopy196;

  /// Added to shelf snack.
  String get addedToLibrarySnack => _l10n.knowledgeCopy197;

  /// Shown when a candidate has no link.
  String get noLinkAvailable => _l10n.knowledgeCopy198;
}
