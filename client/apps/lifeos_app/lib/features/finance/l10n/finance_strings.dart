/// Feature-local bilingual copy for the Finance feature (EN/AR).
///
/// Kept inside `lib/features/finance/` so shared ARB files stay untouched
/// (Doc 01 §8-11). Arabic follows SCREEN_RESEARCH Chapter 2 §6.2–§6.4:
/// `المال` for the module, `فئة الإنفاق`, `مدة تغطية المصاريف`, `تسجيل`/
/// `إضافة سريعة` instead of `التقاط`, `غير محددة` for unresolved wallets,
/// calm impulse copy, and active-voice plurals for hours/days/transactions.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Finance copy in both supported languages.
class FinanceStrings {
  const FinanceStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory FinanceStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return FinanceStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Arabic plural picker (1 / 2 / 3–10 / 11+).
  String _arPlural(
    int count, {
    required String one,
    required String two,
    required String few,
    required String many,
  }) {
    if (count == 1) return one;
    if (count == 2) return two;
    final mod = count % 100;
    if (mod >= 3 && mod <= 10) return few;
    return many;
  }

  /// Screen title.
  String get title => _l10n.financeCopy1;

  /// Shared calm retry label.
  String get retry => _l10n.financeCopy2;

  /// Shared cancel label.
  String get cancel => _l10n.financeCopy3;

  /// Shared save label.
  String get save => _l10n.financeCopy4;

  /// Busy/saving label.
  String get saving => _l10n.financeCopy5;

  /// Shared close label.
  String get close => _l10n.financeCopy6;

  /// Shared undo label.
  String get undo => _l10n.financeCopy7;

  /// Shared edit label.
  String get edit => _l10n.financeCopy8;

  /// Shared delete label.
  String get delete => _l10n.financeCopy9;

  /// Shared loading line.
  String get loading => _l10n.financeCopy10;

  /// Offline/Cached indicator copy.
  String get offlineBanner => _l10n.financeCopy11;

  /// Fallback label when a bucket is unknown / needs a category.
  String get needsReview => _l10n.financeCopy12;

  /// Wallet fallback when an account could not be resolved.
  String get walletUnresolved => _l10n.financeCopy13;

  /// Amount field label.
  String get amountLabel => _l10n.financeCopy14;

  /// Wallet field label.
  String get walletLabel => _l10n.financeCopy15;

  /// Bucket display label (Chapter 2 unified taxonomy).
  String bucketLabel(IntentBucket bucket) => switch (bucket) {
    IntentBucket.essentialNeed => _l10n.financeCopy16,
    IntentBucket.businessInvestment => _l10n.financeCopy17,
    IntentBucket.selfGrowth => _l10n.financeCopy18,
    IntentBucket.charityFamily => _l10n.financeCopy19,
    IntentBucket.lifestyleWant => _l10n.financeCopy20,
    IntentBucket.internalTransfer => _l10n.financeCopy21,
    IntentBucket.debtReimbursable => _l10n.financeCopy22,
  };

  /// Maps an API problem `code` to calm localized copy.
  String failureMessage(String? code, {String? fallback}) => switch (code) {
    'account_has_transactions' => walletDeleteHasTransactions,
    'currency_immutable' => walletCurrencyImmutable,
    'unparseable_sms' => unparseableSms,
    'account_unresolved' => accountUnresolved,
    'currency_mismatch' => transferCurrencyMismatch,
    'invalid_request' => invalidRequest,
    'not_found' => notFound,
    'idempotency_conflict' => conflictRetry,
    _ => fallback ?? saveFailed,
  };

  // ---------------------------------------------------------------- Dashboard

  /// Dashboard empty-state title.
  String get dashboardEmptyTitle => _l10n.financeCopy23;

  /// Dashboard empty-state guidance.
  String get dashboardEmptyMessage => _l10n.financeCopy24;

  /// Add-wallet CTA.
  String get addWallet => _l10n.financeCopy25;

  /// Dashboard error title.
  String get dashboardErrorTitle => _l10n.financeCopy26;

  /// Dashboard error guidance.
  String get dashboardErrorMessage => _l10n.financeCopy27;

  /// Wallets section title.
  String get walletsTitle => _l10n.financeCopy28;

  /// Hero total label.
  String get totalBalanceLabel => _l10n.financeCopy29;

  /// Hero total caption when multiple currencies exist.
  String get perCurrencyNote => _l10n.financeCopy30;

  /// Primary action: open the unified add sheet (expense default).
  String get manualEntry => _l10n.financeCopy31;

  /// Secondary action: add income.
  String get addIncome => _l10n.financeCopy32;

  /// Secondary action: transfer.
  String get transferAction => _l10n.financeCopy33;

  /// Refresh tooltip.
  String get refreshTooltip => _l10n.financeCopy34;

  /// Inbox button tooltip.
  String get inboxTooltip => _l10n.financeCopy35;

  /// Overflow menu tooltip.
  String get overflowTooltip => _l10n.financeCopy36;

  /// Overflow entry: shortcuts setup.
  String get shortcutsSetup => _l10n.financeCopy37;

  /// Finance pending-triage banner copy.
  String pendingTriageBanner(int count) {
    if (isArabic) {
      return _arPlural(
        count,
        one: 'عملية واحدة بحاجة إلى تصنيف',
        two: 'عمليتان بحاجة إلى تصنيف',
        few: '$count عمليات بحاجة إلى تصنيف',
        many: '$count عملية بحاجة إلى تصنيف',
      );
    }
    return count == 1
        ? '1 transaction needs a category'
        : '$count transactions need a category';
  }

  /// Banner review action.
  String get reviewNow => _l10n.financeCopy38;

  /// Intent ring section title.
  String get intentRingTitle => _l10n.financeCopy39;

  /// Accessibility summary for the ring chart.
  String intentRingSemantics(String parts) => _l10n.financeCopy40(parts);

  /// Empty ring copy when nothing has been spent.
  String get noSpendingYet => _l10n.financeCopy41;

  /// Cashflow vs runway section title.
  String get cashflowTitle => _l10n.financeCopy42;

  /// Income row label.
  String get cashflowIncome => _l10n.financeCopy43;

  /// Spending row label.
  String get cashflowExpense => _l10n.financeCopy44;

  /// Net cashflow label.
  String get cashflowNet => _l10n.financeCopy45;

  /// This-month stat heading.
  String get thisMonthLabel => _l10n.financeCopy46;

  /// Runway row label.
  String get runwayLabel => _l10n.financeCopy47;

  /// Runway months value with localized plural, e.g. `9.5 months`.
  String runwayMonths(String months) {
    if (isArabic) {
      final parsed = int.tryParse(months);
      if (parsed == null) return '$months أشهر';
      return _arPlural(
        parsed,
        one: 'شهر واحد',
        two: 'شهران',
        few: '$parsed أشهر',
        many: '$parsed شهرًا',
      );
    }
    if (months == '1') return '1 month';
    return '$months months';
  }

  /// Runway explanation copy.
  String get runwayExplanation => _l10n.financeCopy48;

  /// Runway unavailable copy.
  String get runwayNoData => _l10n.financeCopy49;

  /// Recurring bills section title.
  String get billsTitle => _l10n.financeCopy50;

  /// Recurring bills empty copy.
  String get billsEmpty => _l10n.financeCopy51;

  /// Bill due-in copy with pluralized hours.
  String billDueIn(int hours) {
    if (isArabic) {
      if (hours <= 0) return 'تستحق الآن';
      return _arPlural(
        hours,
        one: 'تستحق خلال ساعة',
        two: 'تستحق خلال ساعتين',
        few: 'تستحق خلال $hours ساعات',
        many: 'تستحق خلال $hours ساعة',
      );
    }
    if (hours <= 0) return 'Due now';
    if (hours == 1) return 'Due in 1 hour';
    return 'Due in $hours hours';
  }

  /// Overdue bill copy.
  String get billOverdue => _l10n.financeCopy52;

  /// Mark-paid action.
  String get billMarkPaid => _l10n.financeCopy53;

  /// Snooze action.
  String get billSnooze => _l10n.financeCopy54;

  /// Add bill action.
  String get billAdd => _l10n.financeCopy55;

  /// Weekly cadence.
  String get cadenceWeekly => _l10n.financeCopy56;

  /// Monthly cadence.
  String get cadenceMonthly => _l10n.financeCopy57;

  /// Custom cadence.
  String get cadenceCustom => _l10n.financeCopy58;

  /// Cadence label helper.
  String cadenceLabel(String cadence) => switch (cadence) {
    'weekly' => cadenceWeekly,
    'monthly' => cadenceMonthly,
    _ => cadenceCustom,
  };

  /// Bill form title label.
  String get billTitleLabel => _l10n.financeCopy59;

  /// Bill form amount label.
  String get billAmountLabel => _l10n.financeCopy14;

  /// Bill form next-due label.
  String get billNextDueLabel => _l10n.financeCopy60;

  /// Bill form alert-lead label.
  String get billAlertLeadLabel => _l10n.financeCopy61;

  /// Bill form type heading.
  String get billTypeLabel => _l10n.financeCopy62;

  /// Bill form type: bill.
  String get billTypeBill => _l10n.financeCopy63;

  /// Bill form cadence heading.
  String get billCadenceLabel => _l10n.financeCopy64;

  /// Bill form type: income.
  String get billTypeIncome => _l10n.financeCopy65;

  /// Bill form account label.
  String get billAccountLabel => _l10n.financeCopy66;

  /// Save bill CTA.
  String get billSave => _l10n.financeCopy67;

  /// Bill save failure.
  String get billSaveFailed => _l10n.financeCopy68;

  /// Bill delete confirmation title.
  String get billDeleteConfirmTitle => _l10n.financeCopy69;

  /// Bill delete confirmation message.
  String get billDeleteConfirmMessage => _l10n.financeCopy70;

  /// Bill marked paid feedback.
  String get billPaid => _l10n.financeCopy71;

  /// Bill title required validation.
  String get billTitleRequired => _l10n.financeCopy72;

  /// Bill alert lead validation.
  String get billAlertLeadInvalid => _l10n.financeCopy73;

  /// Bill saved feedback.
  String get billSaved => _l10n.financeCopy74;

  /// Bill deleted feedback.
  String get billDeleted => _l10n.financeCopy75;

  /// Bill snoozed feedback.
  String get billSnoozed => _l10n.financeCopy76;

  /// Bill action failure.
  String get billActionFailed => _l10n.financeCopy77;

  /// Search field hint.
  String get searchHint => _l10n.financeCopy78;

  /// Clear search label.
  String get searchClear => _l10n.financeCopy79;

  /// Empty search results title.
  String get searchEmptyTitle => _l10n.financeCopy80;

  /// Empty search results guidance.
  String get searchEmptyMessage => _l10n.financeCopy81;

  /// Offline local-search note.
  String get searchOfflineNote => _l10n.financeCopy82;

  /// Result count line with plural.
  String searchResultsCount(int count) {
    if (isArabic) {
      return _arPlural(
        count,
        one: 'عملية واحدة',
        two: 'عمليتان',
        few: '$count عمليات',
        many: '$count عملية',
      );
    }
    return count == 1 ? '1 transaction' : '$count transactions';
  }

  /// Filter chip: all.
  String get filterAll => _l10n.financeCopy83;

  /// Filter chip: needs category.
  String get filterNeedsReview => _l10n.financeCopy12;

  /// Filter chip: this month.
  String get filterThisMonth => _l10n.financeCopy46;

  /// Filter chip: last 30 days.
  String get filterLast30Days => _l10n.financeCopy84;

  /// Filter chip: any date.
  String get filterAnyDate => _l10n.financeCopy85;

  /// Clear filters action.
  String get filterClear => _l10n.financeCopy86;

  /// Load more button.
  String get loadMore => _l10n.financeCopy87;

  /// Loading more line.
  String get loadingMore => _l10n.financeCopy88;

  /// Transactions section title.
  String get transactionsTitle => _l10n.financeCopy89;

  /// No transactions copy.
  String get transactionsEmptyTitle => _l10n.financeCopy90;

  /// No transactions guidance.
  String get transactionsEmptyMessage => _l10n.financeCopy91;

  /// Date group label: today.
  String get dateToday => _l10n.financeCopy92;

  /// Date group label: yesterday.
  String get dateYesterday => _l10n.financeCopy93;

  /// Leads tab.
  String get ledgerTab => _l10n.financeCopy94;

  /// Insights tab.
  String get insightsTab => _l10n.financeCopy95;

  /// Bills tab.
  String get billsTab => _l10n.financeCopy96;

  /// All wallets filter label.
  String get allWalletsLabel => _l10n.financeCopy97;

  // ------------------------------------------------------- Transaction detail

  /// Transaction detail sheet title.
  String get transactionDetailTitle => _l10n.financeCopy98;

  /// Edit transaction title.
  String get editTransactionTitle => _l10n.financeCopy99;

  /// Delete transaction action.
  String get deleteTransaction => _l10n.financeCopy9;

  /// Delete confirmation title.
  String get deleteTransactionConfirmTitle => _l10n.financeCopy100;

  /// Delete confirmation message.
  String get deleteTransactionConfirmMessage => _l10n.financeCopy101;

  /// Transaction updated feedback.
  String get transactionUpdated => _l10n.financeCopy102;

  /// Transaction deleted feedback.
  String get transactionDeleted => _l10n.financeCopy103;

  /// Transaction delete failure.
  String get transactionDeleteFailed => _l10n.financeCopy104;

  /// Transaction update failure.
  String get transactionUpdateFailed => _l10n.financeCopy105;

  /// Source field label.
  String get sourceLabel => _l10n.financeCopy106;

  /// Source kind: SMS.
  String get sourceSms => _l10n.financeCopy107;

  /// Source kind: manual.
  String get sourceManual => _l10n.financeCopy108;

  /// Source kind: quick add.
  String get sourceQuickAdd => _l10n.financeCopy109;

  /// Source kind label helper.
  String sourceKindLabel(String? kind) => switch (kind) {
    'sms' => sourceSms,
    'quick_add' => sourceQuickAdd,
    'manual' => sourceManual,
    _ => sourceUnknown,
  };

  /// Unknown source.
  String get sourceUnknown => _l10n.financeCopy110;

  /// Original SMS label.
  String get originalMessage => _l10n.financeCopy111;

  /// Show original message action.
  String get showOriginalMessage => _l10n.financeCopy112;

  /// Hide original message action.
  String get hideOriginalMessage => _l10n.financeCopy113;

  /// Parser confidence line.
  String confidenceLabel(int percent) =>
      _l10n.financeCopy114((percent).toString());

  /// Date field label.
  String get dateLabel => _l10n.financeCopy115;

  /// Merchant field label.
  String get merchantLabel => _l10n.financeCopy116;

  /// Counterparty field label.
  String get counterpartyLabel => _l10n.financeCopy117;

  /// Pick date action.
  String get pickDate => _l10n.financeCopy118;

  // ------------------------------------------------------------ Manual entry

  /// Quick manual entry sheet title.
  String get manualEntryTitle => _l10n.financeCopy119;

  /// Quick manual entry hint (natural-language mode).
  String get manualEntryHint => _l10n.financeCopy120;

  /// Quick manual entry submit (natural-language mode).
  String get manualEntrySubmit => _l10n.financeCopy121;

  /// Structured save CTA.
  String get saveTransaction => _l10n.financeCopy122;

  /// Quick manual entry failure copy.
  String get manualEntryFailed => _l10n.financeCopy123;

  /// Natural-language section label.
  String get quickAddLabel => _l10n.financeCopy124;

  /// Segmented: expense.
  String get segmentedExpense => _l10n.financeCopy125;

  /// Segmented: income.
  String get segmentedIncome => _l10n.financeCopy65;

  /// Segmented: transfer.
  String get segmentedTransfer => _l10n.financeCopy33;

  /// Amount validation: required.
  String get amountRequired => _l10n.financeCopy126;

  /// Amount validation: invalid format.
  String get amountInvalid => _l10n.financeCopy127;

  /// Amount validation: negative.
  String get amountNegative => _l10n.financeCopy128;

  /// Amount validation: must be positive.
  String get amountPositive => _l10n.financeCopy129;

  /// Wallet required validation.
  String get accountRequired => _l10n.financeCopy130;

  /// Transfer needs two different wallets.
  String get transferAccountsRequired => _l10n.financeCopy131;

  /// Transfer currency mismatch.
  String get transferCurrencyMismatch => _l10n.financeCopy132;

  /// No wallets guidance.
  String get noWalletsForEntry => _l10n.financeCopy133;

  /// Party field hint.
  String get partyHint => _l10n.financeCopy134;

  /// Optional note hint.
  String get noteHint => _l10n.financeCopy135;

  /// Note field label.
  String get noteLabel => _l10n.financeCopy136;

  /// Transfer from label.
  String get transferFromLabel => _l10n.financeCopy137;

  /// Transfer to label.
  String get transferToLabel => _l10n.financeCopy138;

  /// Currency mismatch copy.
  String get currencyMismatch => _l10n.financeCopy139;

  /// Account unresolved error copy.
  String get accountUnresolved => _l10n.financeCopy140;

  /// Generic invalid request copy.
  String get invalidRequest => _l10n.financeCopy141;

  /// Not found copy.
  String get notFound => _l10n.financeCopy142;

  /// Generic save failure copy.
  String get saveFailed => _l10n.financeCopy143;

  /// Idempotency conflict copy.
  String get conflictRetry => _l10n.financeCopy144;

  /// Unparseable SMS copy.
  String get unparseableSms => _l10n.financeCopy145;

  /// Added expense feedback.
  String get addedExpense => _l10n.financeCopy146;

  /// Added income feedback.
  String get addedIncome => _l10n.financeCopy147;

  /// Added transfer feedback.
  String get addedTransfer => _l10n.financeCopy148;

  /// Undo failure copy.
  String get undoFailed => _l10n.financeCopy149;

  // -------------------------------------------------------------- Wallet form

  /// New wallet sheet title.
  String get newWalletTitle => _l10n.financeCopy150;

  /// Edit wallet sheet title.
  String get editWalletTitle => _l10n.financeCopy151;

  /// Adjust balance sheet title.
  String get adjustBalanceTitle => _l10n.financeCopy152;

  /// Wallet name field hint.
  String get walletNameHint => _l10n.financeCopy153;

  /// Wallet name field label.
  String get walletNameLabel => _l10n.financeCopy153;

  /// Wallet name required validation.
  String get walletNameRequired => _l10n.financeCopy154;

  /// Wallet name too long validation.
  String get walletNameTooLong => _l10n.financeCopy155;

  /// Wallet type field label.
  String get walletTypeLabel => _l10n.financeCopy156;

  /// Currency field label.
  String get currencyLabel => _l10n.financeCopy157;

  /// Opening balance field label.
  String get openingBalanceLabel => _l10n.financeCopy158;

  /// Opening balance hint.
  String get openingBalanceHint => '0.00';

  /// Opening balance invalid validation.
  String get openingBalanceInvalid => _l10n.financeCopy159;

  /// Opening balance negative validation.
  String get openingBalanceNegative => _l10n.financeCopy160;

  /// Actual balance field label.
  String get actualBalanceLabel => _l10n.financeCopy161;

  /// Actual balance invalid validation.
  String get actualBalanceInvalid => _l10n.financeCopy162;

  /// Adjustment note label.
  String get adjustBalanceNote => _l10n.financeCopy163;

  /// Adjust balance help copy.
  String get adjustBalanceHelp => _l10n.financeCopy164;

  /// Save balance action.
  String get adjustBalanceAction => _l10n.financeCopy165;

  /// Balance adjusted feedback.
  String get balanceAdjusted => _l10n.financeCopy166;

  /// Edit action.
  String get editWalletAction => _l10n.financeCopy8;

  /// Adjust balance action label.
  String get adjustBalanceActionLabel => _l10n.financeCopy152;

  /// Delete wallet action.
  String get deleteWallet => _l10n.financeCopy167;

  /// Delete wallet confirmation title.
  String get deleteWalletConfirmTitle => _l10n.financeCopy168;

  /// Delete wallet confirmation message.
  String get deleteWalletConfirmMessage => _l10n.financeCopy169;

  /// 409 account_has_transactions message.
  String get walletDeleteHasTransactions => _l10n.financeCopy170;

  /// 422 currency_immutable message.
  String get walletCurrencyImmutable => _l10n.financeCopy171;

  /// Wallet cash type label.
  String get walletTypeCash => _l10n.financeCopy172;

  /// Bank wallet type label.
  String get walletTypeBank => _l10n.financeCopy173;

  /// Mobile wallet type label.
  String get walletTypeWallet => _l10n.financeCopy174;

  /// Credit card type label.
  String get walletTypeCreditCard => _l10n.financeCopy175;

  /// Investment type label.
  String get walletTypeInvestment => _l10n.financeCopy176;

  /// Business type label.
  String get walletTypeBusiness => _l10n.financeCopy177;

  /// Account type label helper covering all six types.
  String walletTypeLabelFor(String accountType) => switch (accountType) {
    'cash' => walletTypeCash,
    'bank' => walletTypeBank,
    'credit_card' => walletTypeCreditCard,
    'wallet' => walletTypeWallet,
    'investment' => walletTypeInvestment,
    'business' => walletTypeBusiness,
    _ => walletTypeWallet,
  };

  /// Wallet create failure copy.
  String get walletCreateFailed => _l10n.financeCopy178;

  /// Wallet save failure copy.
  String get walletSaveFailed => _l10n.financeCopy179;

  /// Wallet deleted feedback.
  String get walletDeleted => _l10n.financeCopy180;

  // ------------------------------------------------------------------- Triage

  /// Triage sheet title.
  String get triageTitle => _l10n.financeCopy35;

  /// Progress label, e.g. `1 of 3`.
  String triageProgress(int current, int total) =>
      _l10n.financeCopy181((current).toString(), (total).toString());

  /// Triage empty-state title.
  String get triageEmptyTitle => _l10n.financeCopy182;

  /// Triage empty-state guidance.
  String get triageEmptyMessage => _l10n.financeCopy183;

  /// Triage empty-state action.
  String get triageEmptyAction => _l10n.financeCopy184;

  /// Triage error title.
  String get triageErrorTitle => _l10n.financeCopy185;

  /// Triage error guidance.
  String get triageErrorMessage => _l10n.financeCopy27;

  /// Triage offline copy.
  String get triageOfflineBanner => _l10n.financeCopy186;

  /// Predicted bucket caption.
  String get predictedBucket => _l10n.financeCopy187;

  /// Bucket selector caption.
  String get bucketSelectorLabel => _l10n.financeCopy188;

  /// Merchant/counterparty label.
  String get partyLabel => _l10n.financeCopy189;

  /// Confirm CTA.
  String get confirm => _l10n.financeCopy190;

  /// Close action.
  String get dismiss => _l10n.financeCopy6;

  /// Skip action (explicit button + swipe).
  String get skip => _l10n.financeCopy191;

  /// Hint shown when no category is selected yet.
  String get chooseCategoryHint => _l10n.financeCopy192;

  /// Impulse warning pill copy (calm, truthful).
  String get impulseWarning => _l10n.financeCopy193;

  /// Saved confirmation feedback.
  String get confirmed => _l10n.financeCopy194;

  /// Offline queued confirmation feedback.
  String get savedOffline => _l10n.financeCopy195;

  /// Triage confirm failure copy.
  String get triageConfirmFailed => _l10n.financeCopy196;

  /// Finish summary title.
  String get triageCompletedTitle => _l10n.financeCopy197;

  /// Finish summary message with localized plural.
  String triageCompletedMessage(int count) {
    if (isArabic) {
      if (count == 0) return 'لا عمليات للتصنيف';
      return _arPlural(
        count,
        one: 'تم تصنيف عملية واحدة',
        two: 'تم تصنيف عمليتين',
        few: 'تم تصنيف $count عمليات',
        many: 'تم تصنيف $count عملية',
      );
    }
    return count == 1
        ? '1 transaction categorized'
        : '$count transactions categorized';
  }

  /// Finish summary by-bucket heading.
  String get triageReviewSummary => _l10n.financeCopy198;

  /// Finish summary action.
  String get triageDoneAction => _l10n.financeCopy199;

  /// Keyboard shortcuts hint (desktop).
  String get triageKeyboardHint => _l10n.financeCopy200;

  /// Unknown party fallback.
  String get unknownParty => _l10n.financeCopy201;

  // ------------------------------------------------------------------- Wizard
  // Wizard + sandbox copy is owned by T-P5-07 / T-W2-04; values stay verbatim
  // so the off-limits wizard surface and its tests keep compiling/passing.

  /// Wizard screen title.
  String get wizardTitle => _l10n.financeCopy202;

  /// Wizard intro copy.
  String get wizardIntro => _l10n.financeCopy203;

  /// Wizard source name fallback (metadata display names win when present).
  String sourceName(String type) => switch (type) {
    'apple_pay' => _l10n.financeCopy204,
    'banque_misr' => _l10n.financeCopy205,
    'cib' => _l10n.financeCopy206,
    'nbe' => _l10n.financeCopy207,
    'qnb' => _l10n.financeCopy208,
    'instapay' => _l10n.financeCopy209,
    'vodafone_cash' => _l10n.financeCopy210,
    _ => type,
  };

  /// Wizard source summary line.
  String sourceSummary(String type) => switch (type) {
    'apple_pay' => _l10n.financeCopy211,
    'banque_misr' => _l10n.financeCopy212,
    'cib' => _l10n.financeCopy213,
    'nbe' => _l10n.financeCopy212,
    'qnb' => _l10n.financeCopy212,
    'instapay' => _l10n.financeCopy214,
    'vodafone_cash' => _l10n.financeCopy215,
    _ => '',
  };

  /// Back-to-sources action.
  String get wizardAllSources => _l10n.financeCopy216;

  /// Back-to-automation action from the preview step.
  String get wizardBackToAutomation => _l10n.financeCopy217;

  /// Step progress labels.
  String get wizardStepSource => _l10n.financeCopy106;

  /// Step 2 label.
  String get wizardStepAutomation => _l10n.financeCopy218;

  /// Step 3 label.
  String get wizardStepTest => _l10n.financeCopy219;

  /// Accessibility label for one progress step.
  String wizardStepSemantics(int step, int total, String label) =>
      _l10n.financeCopy220(
        (step).toString(),
        (total).toString(),
        label,
      );

  /// Source list heading.
  String get wizardChooseSource => _l10n.financeCopy221;

  /// Template metadata loading line.
  String get wizardLoadingTemplates => _l10n.financeCopy222;

  /// Template metadata failure title (bundled fallback stays visible).
  String get templatesErrorTitle => _l10n.financeCopy223;

  /// Template metadata failure guidance.
  String get templatesErrorMessage => _l10n.financeCopy224;

  /// Step list heading.
  String get wizardStepsTitle => _l10n.financeCopy225;

  /// Numbered wizard instruction for the given source/step index.
  List<String> wizardSteps(String type) {
    if (type == 'apple_pay') {
      return [
        _l10n.financeCopy226,
        _l10n.financeCopy227,
        _l10n.financeCopy228,
        _l10n.financeCopy229,
      ];
    }
    return [
      _l10n.financeCopy230,
      _l10n.financeCopy231,
      _l10n.financeCopy227,
      _l10n.financeCopy232,
      _l10n.financeCopy229,
    ];
  }

  /// Sender IDs section label.
  String get wizardSenderIdsTitle => _l10n.financeCopy233;

  /// Sender IDs helper.
  String get wizardSenderHint => _l10n.financeCopy234;

  /// Trigger keywords section label.
  String get wizardKeywordsTitle => _l10n.financeCopy235;

  /// Apple Pay no-template explanation.
  String get wizardApplePayExplanation => _l10n.financeCopy236;

  /// Template share card title.
  String get wizardTemplateTitle => _l10n.financeCopy237;

  /// Template share card body (honest: JSON configuration, not .shortcut).
  String get wizardTemplateBody => _l10n.financeCopy238;

  /// 1-tap template share button.
  String get shareTemplate => _l10n.financeCopy239;

  /// Template share button label while the host call is in flight.
  String get sharingTemplate => _l10n.financeCopy240;

  /// Template shared feedback with the shared file name (bidi-isolated).
  String templateShared(String name) => _l10n.financeCopy241(name);

  /// Template share failure copy.
  String get templateShareFailed => _l10n.financeCopy242;

  /// Template share retry label.
  String get templateShareRetry => _l10n.financeCopy243;

  /// Continue to the parser preview step.
  String get wizardContinueToPreview => _l10n.financeCopy244;

  /// Desktop side explanation title.
  String get wizardSideTitle => _l10n.financeCopy245;

  /// Desktop side explanation bullet 1.
  String get wizardSideBullet1 => _l10n.financeCopy246;

  /// Desktop side explanation bullet 2.
  String get wizardSideBullet2 => _l10n.financeCopy247;

  /// Desktop side explanation bullet 3.
  String get wizardSideBullet3 => _l10n.financeCopy248;

  /// Platform gate title (non-iOS).
  String get wizardUnavailableTitle => _l10n.financeCopy249;

  /// Platform gate explanation (non-iOS, no iOS steps).
  String get wizardUnavailableMessage => _l10n.financeCopy250;

  /// Platform gate alternatives heading.
  String get wizardUnavailableAlternativeTitle => _l10n.financeCopy251;

  /// Platform gate alternatives body.
  String get wizardUnavailableAlternative => _l10n.financeCopy252;

  /// Entry card title.
  String get wizardEntryTitle => _l10n.financeCopy253;

  /// Entry card subtitle when iOS Shortcuts is supported.
  String get wizardEntrySubtitleIos => _l10n.financeCopy254;

  /// Entry card subtitle on non-iOS platforms.
  String get wizardEntrySubtitleUnavailable => _l10n.financeCopy255;

  /// Sandbox box title.
  String get sandboxTitle => _l10n.financeCopy256;

  /// Sandbox helper text (shown once).
  String get sandboxHint => _l10n.financeCopy257;

  /// Truthful dry-run note.
  String get sandboxDryRunNote => _l10n.financeCopy258;

  /// Sandbox text field label.
  String get sandboxFieldLabel => _l10n.financeCopy259;

  /// Sandbox text field example placeholder.
  String get sandboxHintExample => _l10n.financeCopy260;

  /// Sandbox test button.
  String get sandboxTest => _l10n.financeCopy261;

  /// Sandbox testing line.
  String get sandboxTesting => _l10n.financeCopy262;

  /// Empty input validation title.
  String get sandboxEmptyTitle => _l10n.financeCopy263;

  /// Empty input validation guidance.
  String get sandboxEmptyMessage => _l10n.financeCopy264;

  /// Sandbox amount label.
  String get sandboxAmountLabel => _l10n.financeCopy14;

  /// Sandbox direction label (debit).
  String get sandboxDirectionDebit => _l10n.financeCopy125;

  /// Sandbox direction label (credit).
  String get sandboxDirectionCredit => _l10n.financeCopy65;

  /// Sandbox merchant label.
  String get sandboxMerchantLabel => _l10n.financeCopy116;

  /// Sandbox counterparty label.
  String get sandboxCounterpartyLabel => _l10n.financeCopy265;

  /// Sandbox institution label.
  String get sandboxInstitutionLabel => _l10n.financeCopy266;

  /// Sandbox wallet guess label.
  String get sandboxAccountLabel => _l10n.financeCopy267;

  /// Wallet fallback when none matched (never "Needs Review").
  String get sandboxAccountUnmatched => _l10n.financeCopy268;

  /// Sandbox predicted category label.
  String get sandboxBucketLabel => _l10n.financeCopy269;

  /// Predicted category fallback.
  String get sandboxUnclassified => _l10n.financeCopy270;

  /// Server rejected the message as unparseable title.
  String get sandboxUnparseableTitle => _l10n.financeCopy271;

  /// Server rejected the message as unparseable guidance.
  String get sandboxUnparseableMessage => _l10n.financeCopy272;

  /// Sandbox generic failure title.
  String get sandboxFailedTitle => _l10n.financeCopy273;

  /// Sandbox generic failure guidance.
  String get sandboxFailedMessage => _l10n.financeCopy27;

  /// Sandbox offline copy.
  String get sandboxOffline => _l10n.financeCopy274;
}
