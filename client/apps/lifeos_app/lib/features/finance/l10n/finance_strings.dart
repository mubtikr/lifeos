/// Feature-local bilingual copy for the Finance feature (EN/AR).
///
/// Kept inside `lib/features/finance/` so shared ARB files stay untouched
/// (Doc 01 §8-11). Arabic follows SCREEN_RESEARCH Chapter 2 §6.2–§6.4:
/// `المال` for the module, `فئة الإنفاق`, `مدة تغطية المصاريف`, `تسجيل`/
/// `إضافة سريعة` instead of `التقاط`, `غير محددة` for unresolved wallets,
/// calm impulse copy, and active-voice plurals for hours/days/transactions.
library;

import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Finance copy in both supported languages.
class FinanceStrings {
  const FinanceStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory FinanceStrings.of(BuildContext context) => FinanceStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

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
  String get title => _t('Finance', 'المال');

  /// Shared calm retry label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared save label.
  String get save => _t('Save', 'حفظ');

  /// Busy/saving label.
  String get saving => _t('Saving…', 'جارٍ الحفظ…');

  /// Shared close label.
  String get close => _t('Close', 'إغلاق');

  /// Shared undo label.
  String get undo => _t('Undo', 'تراجع');

  /// Shared edit label.
  String get edit => _t('Edit', 'تعديل');

  /// Shared delete label.
  String get delete => _t('Delete', 'حذف');

  /// Shared loading line.
  String get loading => _t('Loading your money…', 'جارٍ تحميل أموالك…');

  /// Offline/Cached indicator copy.
  String get offlineBanner => _t(
    'Showing cached data — will sync when online',
    'تُعرض بيانات محفوظة على جهازك — ستتحدّث عند عودة الاتصال',
  );

  /// Fallback label when a bucket is unknown / needs a category.
  String get needsReview => _t('Needs category', 'بحاجة إلى تصنيف');

  /// Wallet fallback when an account could not be resolved.
  String get walletUnresolved => _t('Not set', 'غير محددة');

  /// Amount field label.
  String get amountLabel => _t('Amount', 'المبلغ');

  /// Wallet field label.
  String get walletLabel => _t('Wallet', 'المحفظة');

  /// Bucket display label (Chapter 2 unified taxonomy).
  String bucketLabel(IntentBucket bucket) => switch (bucket) {
    IntentBucket.essentialNeed => _t('Essential Needs', 'احتياجات أساسية'),
    IntentBucket.businessInvestment => _t(
      'Business Investment',
      'استثمار في العمل',
    ),
    IntentBucket.selfGrowth => _t('Self-Growth', 'تطوير ذاتي'),
    IntentBucket.charityFamily => _t('Charity & Family', 'صدقة وعائلة'),
    IntentBucket.lifestyleWant => _t('Lifestyle & Wants', 'ترفيه ورغبات'),
    IntentBucket.internalTransfer => _t(
      'Internal Transfer',
      'تحويل بين حساباتك',
    ),
    IntentBucket.debtReimbursable => _t('Receivable', 'دَين / مستحقات'),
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
  String get dashboardEmptyTitle => _t(
    'Add your first wallet',
    'أضف أول محفظة',
  );

  /// Dashboard empty-state guidance.
  String get dashboardEmptyMessage => _t(
    'Add your first wallet to see your money at a glance.',
    'أضف أول محفظة لتتابع رصيدك وإنفاقك في مكان واحد.',
  );

  /// Add-wallet CTA.
  String get addWallet => _t('Add wallet', 'أضف محفظة');

  /// Dashboard error title.
  String get dashboardErrorTitle => _t(
    "Couldn't load your finance view",
    'تعذر تحميل أموالك',
  );

  /// Dashboard error guidance.
  String get dashboardErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Wallets section title.
  String get walletsTitle => _t('Wallets', 'المحافظ');

  /// Hero total label.
  String get totalBalanceLabel => _t('Total balance', 'إجمالي الرصيد');

  /// Hero total caption when multiple currencies exist.
  String get perCurrencyNote => _t(
    'Each currency is shown separately.',
    'كل عملة تظهر منفصلة.',
  );

  /// Primary action: open the unified add sheet (expense default).
  String get manualEntry => _t('Log expense', 'أضف عملية');

  /// Secondary action: add income.
  String get addIncome => _t('Add income', 'أضف دخلًا');

  /// Secondary action: transfer.
  String get transferAction => _t('Transfer', 'تحويل');

  /// Refresh tooltip.
  String get refreshTooltip => _t('Refresh', 'تحديث');

  /// Inbox button tooltip.
  String get inboxTooltip => _t('Review transactions', 'تصنيف العمليات');

  /// Overflow menu tooltip.
  String get overflowTooltip => _t('More options', 'خيارات أكثر');

  /// Overflow entry: shortcuts setup.
  String get shortcutsSetup => _t('iOS Shortcuts setup', 'إعداد اختصارات iOS');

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
  String get reviewNow => _t('Review', 'راجع الآن');

  /// Intent ring section title.
  String get intentRingTitle => _t('Spending categories', 'فئات الإنفاق');

  /// Accessibility summary for the ring chart.
  String intentRingSemantics(String parts) => _t(
    'Spending by category: $parts',
    'الإنفاق حسب الفئة: $parts',
  );

  /// Empty ring copy when nothing has been spent.
  String get noSpendingYet => _t(
    'No spending in this period yet.',
    'لا إنفاق مسجل في هذه الفترة بعد.',
  );

  /// Cashflow vs runway section title.
  String get cashflowTitle =>
      _t('This month & runway', 'هذا الشهر ومدة تغطية المصاريف');

  /// Income row label.
  String get cashflowIncome => _t('Income', 'الدخل');

  /// Spending row label.
  String get cashflowExpense => _t('Spending', 'الإنفاق');

  /// Net cashflow label.
  String get cashflowNet => _t('Net', 'الصافي');

  /// This-month stat heading.
  String get thisMonthLabel => _t('This month', 'هذا الشهر');

  /// Runway row label.
  String get runwayLabel => _t('Runway', 'مدة تغطية المصاريف');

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
  String get runwayExplanation => _t(
    'How long your liquid balances cover essential spending at the current '
        'monthly pace.',
    'كم تكفي أرصدتك السائلة لتغطية المصروفات الأساسية بالوتيرة الشهرية '
        'الحالية.',
  );

  /// Runway unavailable copy.
  String get runwayNoData => _t(
    'Add a few essential expenses to estimate your runway.',
    'أضف بعض المصروفات الأساسية لنحسب لك مدة تغطية أموالك.',
  );

  /// Recurring bills section title.
  String get billsTitle =>
      _t('Recurring bills', 'الفواتير والاشتراكات المتكررة');

  /// Recurring bills empty copy.
  String get billsEmpty => _t(
    'No bills due in the next 3 days',
    'لا توجد فواتير مستحقة خلال الأيام الثلاثة القادمة',
  );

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
  String get billOverdue => _t('Overdue', 'متأخرة');

  /// Mark-paid action.
  String get billMarkPaid => _t('Mark paid', 'علّمها مدفوعة');

  /// Snooze action.
  String get billSnooze => _t('Snooze 1 day', 'أجّل يومًا');

  /// Add bill action.
  String get billAdd => _t('Add bill', 'أضف فاتورة');

  /// Weekly cadence.
  String get cadenceWeekly => _t('Weekly', 'أسبوعيًا');

  /// Monthly cadence.
  String get cadenceMonthly => _t('Monthly', 'شهريًا');

  /// Custom cadence.
  String get cadenceCustom => _t('Custom', 'مخصص');

  /// Cadence label helper.
  String cadenceLabel(String cadence) => switch (cadence) {
    'weekly' => cadenceWeekly,
    'monthly' => cadenceMonthly,
    _ => cadenceCustom,
  };

  /// Bill form title label.
  String get billTitleLabel => _t('Title', 'الاسم');

  /// Bill form amount label.
  String get billAmountLabel => _t('Amount', 'المبلغ');

  /// Bill form next-due label.
  String get billNextDueLabel => _t('Next due date', 'تاريخ الاستحقاق القادم');

  /// Bill form alert-lead label.
  String get billAlertLeadLabel =>
      _t('Remind before (hours)', 'التنبيه قبل (ساعات)');

  /// Bill form type heading.
  String get billTypeLabel => _t('Type', 'النوع');

  /// Bill form type: bill.
  String get billTypeBill => _t('Bill', 'فاتورة');

  /// Bill form cadence heading.
  String get billCadenceLabel => _t('Repeat', 'التكرار');

  /// Bill form type: income.
  String get billTypeIncome => _t('Income', 'دخل');

  /// Bill form account label.
  String get billAccountLabel => _t('Wallet (optional)', 'المحفظة (اختياري)');

  /// Save bill CTA.
  String get billSave => _t('Save bill', 'حفظ الفاتورة');

  /// Bill save failure.
  String get billSaveFailed => _t(
    "Couldn't save that bill. Try again.",
    'تعذر حفظ الفاتورة. حاول مجددًا.',
  );

  /// Bill delete confirmation title.
  String get billDeleteConfirmTitle =>
      _t('Delete this bill?', 'هل تريد حذف هذه الفاتورة؟');

  /// Bill delete confirmation message.
  String get billDeleteConfirmMessage => _t(
    'Upcoming reminders stop and past entries stay in your ledger.',
    'ستتوقف التنبيهات القادمة وتبقى العمليات السابقة في سجلك.',
  );

  /// Bill marked paid feedback.
  String get billPaid => _t('Bill marked paid', 'تم تعليم الفاتورة مدفوعة');

  /// Bill title required validation.
  String get billTitleRequired => _t('Enter a title', 'أدخل اسمًا');

  /// Bill alert lead validation.
  String get billAlertLeadInvalid => _t(
    'Enter hours between 1 and 168',
    'أدخل عدد ساعات بين 1 و168',
  );

  /// Bill saved feedback.
  String get billSaved => _t('Bill saved', 'تم حفظ الفاتورة');

  /// Bill deleted feedback.
  String get billDeleted => _t('Bill deleted', 'تم حذف الفاتورة');

  /// Bill snoozed feedback.
  String get billSnoozed => _t('Snoozed by one day', 'تم التأجيل يومًا');

  /// Bill action failure.
  String get billActionFailed => _t(
    "Couldn't update that bill. Try again.",
    'تعذر تحديث الفاتورة. حاول مجددًا.',
  );

  /// Search field hint.
  String get searchHint => _t(
    'Search merchant, party or note…',
    'ابحث عن تاجر أو طرف أو ملاحظة…',
  );

  /// Clear search label.
  String get searchClear => _t('Clear search', 'مسح البحث');

  /// Empty search results title.
  String get searchEmptyTitle => _t(
    'No matching transactions',
    'لا توجد عمليات مطابقة',
  );

  /// Empty search results guidance.
  String get searchEmptyMessage => _t(
    'Try another name or clear the search.',
    'جرّب اسمًا آخر أو امسح البحث.',
  );

  /// Offline local-search note.
  String get searchOfflineNote => _t(
    'Searching saved transactions on this device',
    'نبحث في العمليات المحفوظة على جهازك',
  );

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
  String get filterAll => _t('All', 'الكل');

  /// Filter chip: needs category.
  String get filterNeedsReview => _t('Needs category', 'بحاجة إلى تصنيف');

  /// Filter chip: this month.
  String get filterThisMonth => _t('This month', 'هذا الشهر');

  /// Filter chip: last 30 days.
  String get filterLast30Days => _t('Last 30 days', 'آخر 30 يومًا');

  /// Filter chip: any date.
  String get filterAnyDate => _t('Any date', 'أي تاريخ');

  /// Clear filters action.
  String get filterClear => _t('Clear filters', 'مسح الفلاتر');

  /// Load more button.
  String get loadMore => _t('Load more', 'عرض المزيد');

  /// Loading more line.
  String get loadingMore => _t('Loading more…', 'جارٍ تحميل المزيد…');

  /// Transactions section title.
  String get transactionsTitle => _t('Transactions', 'العمليات');

  /// No transactions copy.
  String get transactionsEmptyTitle => _t(
    'No transactions yet',
    'لا عمليات بعد',
  );

  /// No transactions guidance.
  String get transactionsEmptyMessage => _t(
    'Add an expense or connect SMS alerts to see it here.',
    'أضف مصروفًا أو اربط تنبيهات الرسائل لتظهر هنا.',
  );

  /// Date group label: today.
  String get dateToday => _t('Today', 'اليوم');

  /// Date group label: yesterday.
  String get dateYesterday => _t('Yesterday', 'أمس');

  /// Leads tab.
  String get ledgerTab => _t('Ledger', 'السجل');

  /// Insights tab.
  String get insightsTab => _t('Insights', 'التحليلات');

  /// Bills tab.
  String get billsTab => _t('Bills', 'الفواتير');

  /// All wallets filter label.
  String get allWalletsLabel => _t('All wallets', 'كل المحافظ');

  // ------------------------------------------------------- Transaction detail

  /// Transaction detail sheet title.
  String get transactionDetailTitle =>
      _t('Transaction details', 'تفاصيل العملية');

  /// Edit transaction title.
  String get editTransactionTitle => _t('Edit transaction', 'تعديل العملية');

  /// Delete transaction action.
  String get deleteTransaction => _t('Delete', 'حذف');

  /// Delete confirmation title.
  String get deleteTransactionConfirmTitle =>
      _t('Delete this transaction?', 'هل تريد حذف هذه العملية؟');

  /// Delete confirmation message.
  String get deleteTransactionConfirmMessage => _t(
    'The wallet balance will be adjusted. This cannot be undone.',
    'سيُعدّل رصيد المحفظة. لا يمكن التراجع عن هذا الإجراء.',
  );

  /// Transaction updated feedback.
  String get transactionUpdated =>
      _t('Transaction updated', 'تم تحديث العملية');

  /// Transaction deleted feedback.
  String get transactionDeleted => _t('Transaction deleted', 'تم حذف العملية');

  /// Transaction delete failure.
  String get transactionDeleteFailed => _t(
    "Couldn't delete that transaction. Try again.",
    'تعذر حذف العملية. حاول مجددًا.',
  );

  /// Transaction update failure.
  String get transactionUpdateFailed => _t(
    "Couldn't update that transaction. Try again.",
    'تعذر تحديث العملية. حاول مجددًا.',
  );

  /// Source field label.
  String get sourceLabel => _t('Source', 'المصدر');

  /// Source kind: SMS.
  String get sourceSms => _t('SMS', 'رسالة نصية');

  /// Source kind: manual.
  String get sourceManual => _t('Manual', 'إدخال يدوي');

  /// Source kind: quick add.
  String get sourceQuickAdd => _t('Quick add', 'إضافة سريعة');

  /// Source kind label helper.
  String sourceKindLabel(String? kind) => switch (kind) {
    'sms' => sourceSms,
    'quick_add' => sourceQuickAdd,
    'manual' => sourceManual,
    _ => sourceUnknown,
  };

  /// Unknown source.
  String get sourceUnknown => _t('Not specified', 'غير محددة');

  /// Original SMS label.
  String get originalMessage => _t('Original message', 'الرسالة الأصلية');

  /// Show original message action.
  String get showOriginalMessage =>
      _t('Show original message', 'عرض الرسالة الأصلية');

  /// Hide original message action.
  String get hideOriginalMessage =>
      _t('Hide original message', 'إخفاء الرسالة الأصلية');

  /// Parser confidence line.
  String confidenceLabel(int percent) => _t(
    'Parser confidence $percent%',
    'ثقة التحليل $percent٪',
  );

  /// Date field label.
  String get dateLabel => _t('Date', 'التاريخ');

  /// Merchant field label.
  String get merchantLabel => _t('Merchant', 'التاجر');

  /// Counterparty field label.
  String get counterpartyLabel => _t('Counterparty', 'الطرف');

  /// Pick date action.
  String get pickDate => _t('Choose date', 'اختر التاريخ');

  // ------------------------------------------------------------ Manual entry

  /// Quick manual entry sheet title.
  String get manualEntryTitle => _t('Quick expense', 'إضافة عملية سريعة');

  /// Quick manual entry hint (natural-language mode).
  String get manualEntryHint => _t('e.g. 50 taxi cash', 'مثال: 50 تاكسي كاش');

  /// Quick manual entry submit (natural-language mode).
  String get manualEntrySubmit => _t('Add expense', 'أضف المصروف');

  /// Structured save CTA.
  String get saveTransaction => _t('Save transaction', 'حفظ العملية');

  /// Quick manual entry failure copy.
  String get manualEntryFailed => _t(
    "Couldn't save that expense. Try again.",
    'تعذر حفظ العملية. حاول مجددًا.',
  );

  /// Natural-language section label.
  String get quickAddLabel => _t('Or describe it in words', 'أو اكتبه بكلماتك');

  /// Segmented: expense.
  String get segmentedExpense => _t('Expense', 'مصروف');

  /// Segmented: income.
  String get segmentedIncome => _t('Income', 'دخل');

  /// Segmented: transfer.
  String get segmentedTransfer => _t('Transfer', 'تحويل');

  /// Amount validation: required.
  String get amountRequired => _t('Enter an amount', 'أدخل المبلغ');

  /// Amount validation: invalid format.
  String get amountInvalid => _t(
    'Enter a valid amount like 120.50',
    'أدخل مبلغًا صحيحًا مثل 120.50',
  );

  /// Amount validation: negative.
  String get amountNegative =>
      _t('Amount must be zero or more', 'يجب ألا يكون المبلغ سالبًا');

  /// Amount validation: must be positive.
  String get amountPositive =>
      _t('Amount must be greater than zero', 'يجب أن يكون المبلغ أكبر من صفر');

  /// Wallet required validation.
  String get accountRequired => _t('Choose a wallet', 'اختر محفظة');

  /// Transfer needs two different wallets.
  String get transferAccountsRequired =>
      _t('Choose two different wallets', 'اختر محفظتين مختلفتين');

  /// Transfer currency mismatch.
  String get transferCurrencyMismatch => _t(
    'Choose two wallets with the same currency',
    'اختر محفظتين بالعملة نفسها',
  );

  /// No wallets guidance.
  String get noWalletsForEntry => _t(
    'Add a wallet first to record transactions.',
    'أضف محفظة أولًا لتسجيل العمليات.',
  );

  /// Party field hint.
  String get partyHint => _t('Who was it with?', 'مع من كانت العملية؟');

  /// Optional note hint.
  String get noteHint => _t('Optional note', 'ملاحظة اختيارية');

  /// Note field label.
  String get noteLabel => _t('Note (optional)', 'ملاحظة (اختياري)');

  /// Transfer from label.
  String get transferFromLabel => _t('From wallet', 'من محفظة');

  /// Transfer to label.
  String get transferToLabel => _t('To wallet', 'إلى محفظة');

  /// Currency mismatch copy.
  String get currencyMismatch =>
      _t('This wallet uses a different currency.', 'هذه المحفظة بعملة مختلفة.');

  /// Account unresolved error copy.
  String get accountUnresolved => _t(
    "We couldn't match a wallet for this capture.",
    'تعذر تحديد المحفظة لهذه العملية.',
  );

  /// Generic invalid request copy.
  String get invalidRequest =>
      _t('Check the fields and try again.', 'تحقق من الحقول وحاول مجددًا.');

  /// Not found copy.
  String get notFound =>
      _t("We couldn't find that item anymore.", 'لم نعد نجد هذا العنصر.');

  /// Generic save failure copy.
  String get saveFailed =>
      _t("Couldn't save. Try again.", 'تعذر الحفظ. حاول مجددًا.');

  /// Idempotency conflict copy.
  String get conflictRetry => _t(
    'That request was already sent. Refresh and try again.',
    'تم إرسال الطلب سابقًا. حدّث الصفحة وحاول مجددًا.',
  );

  /// Unparseable SMS copy.
  String get unparseableSms => _t(
    "Couldn't parse that message. Check the text and try again.",
    'تعذر تحليل الرسالة. تحقق من النص وحاول مجددًا.',
  );

  /// Added expense feedback.
  String get addedExpense => _t('Expense added', 'تمت إضافة المصروف');

  /// Added income feedback.
  String get addedIncome => _t('Income added', 'تمت إضافة الدخل');

  /// Added transfer feedback.
  String get addedTransfer => _t('Transfer recorded', 'تم تسجيل التحويل');

  /// Undo failure copy.
  String get undoFailed =>
      _t("Couldn't undo. Try again.", 'تعذر التراجع. حاول مجددًا.');

  // -------------------------------------------------------------- Wallet form

  /// New wallet sheet title.
  String get newWalletTitle => _t('New wallet', 'محفظة جديدة');

  /// Edit wallet sheet title.
  String get editWalletTitle => _t('Edit wallet', 'تعديل المحفظة');

  /// Adjust balance sheet title.
  String get adjustBalanceTitle => _t('Adjust balance', 'تعديل الرصيد');

  /// Wallet name field hint.
  String get walletNameHint => _t('Wallet name', 'اسم المحفظة');

  /// Wallet name field label.
  String get walletNameLabel => _t('Wallet name', 'اسم المحفظة');

  /// Wallet name required validation.
  String get walletNameRequired =>
      _t('Enter a wallet name', 'أدخل اسم المحفظة');

  /// Wallet name too long validation.
  String get walletNameTooLong => _t(
    'Keep the name under 80 characters',
    'اجعل الاسم أقل من 80 حرفًا',
  );

  /// Wallet type field label.
  String get walletTypeLabel => _t('Wallet type', 'نوع المحفظة');

  /// Currency field label.
  String get currencyLabel => _t('Currency', 'العملة');

  /// Opening balance field label.
  String get openingBalanceLabel =>
      _t('Opening balance (optional)', 'الرصيد الافتتاحي (اختياري)');

  /// Opening balance hint.
  String get openingBalanceHint => '0.00';

  /// Opening balance invalid validation.
  String get openingBalanceInvalid => _t(
    'Enter a valid amount like 2500 or 2500.50',
    'أدخل مبلغًا صحيحًا مثل 2500 أو 2500.50',
  );

  /// Opening balance negative validation.
  String get openingBalanceNegative => _t(
    'Opening balance cannot be negative',
    'لا يمكن أن يكون الرصيد الافتتاحي سالبًا',
  );

  /// Actual balance field label.
  String get actualBalanceLabel => _t('Actual balance', 'الرصيد الفعلي');

  /// Actual balance invalid validation.
  String get actualBalanceInvalid => _t(
    'Enter the balance you actually have',
    'أدخل الرصيد الموجود فعليًا',
  );

  /// Adjustment note label.
  String get adjustBalanceNote =>
      _t('Adjustment note (optional)', 'ملاحظة التسوية (اختياري)');

  /// Adjust balance help copy.
  String get adjustBalanceHelp => _t(
    'We add a balancing entry so your ledger matches reality.',
    'نضيف قيد تسوية ليطابق سجلك الواقع.',
  );

  /// Save balance action.
  String get adjustBalanceAction => _t('Save balance', 'حفظ الرصيد');

  /// Balance adjusted feedback.
  String get balanceAdjusted => _t('Balance updated', 'تم تحديث الرصيد');

  /// Edit action.
  String get editWalletAction => _t('Edit', 'تعديل');

  /// Adjust balance action label.
  String get adjustBalanceActionLabel => _t('Adjust balance', 'تعديل الرصيد');

  /// Delete wallet action.
  String get deleteWallet => _t('Delete wallet', 'حذف المحفظة');

  /// Delete wallet confirmation title.
  String get deleteWalletConfirmTitle =>
      _t('Delete this wallet?', 'هل تريد حذف هذه المحفظة؟');

  /// Delete wallet confirmation message.
  String get deleteWalletConfirmMessage => _t(
    'Transactions stay in history but the wallet disappears from your list.',
    'تبقى العمليات في السجل لكن المحفظة تختفي من قائمتك.',
  );

  /// 409 account_has_transactions message.
  String get walletDeleteHasTransactions => _t(
    'This wallet has transactions, so it cannot be deleted.',
    'هذه المحفظة عليها عمليات، لذلك لا يمكن حذفها.',
  );

  /// 422 currency_immutable message.
  String get walletCurrencyImmutable => _t(
    'Currency can no longer change after transactions exist.',
    'لا يمكن تغيير العملة بعد وجود عمليات على المحفظة.',
  );

  /// Wallet cash type label.
  String get walletTypeCash => _t('Cash', 'نقدية');

  /// Bank wallet type label.
  String get walletTypeBank => _t('Bank account', 'حساب بنكي');

  /// Mobile wallet type label.
  String get walletTypeWallet => _t('Mobile wallet', 'محفظة إلكترونية');

  /// Credit card type label.
  String get walletTypeCreditCard => _t('Credit card', 'بطاقة ائتمان');

  /// Investment type label.
  String get walletTypeInvestment => _t('Investments', 'استثمارات');

  /// Business type label.
  String get walletTypeBusiness => _t('Business', 'أعمال');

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
  String get walletCreateFailed => _t(
    "Couldn't add that wallet. Try again.",
    'لم نتمكن من إضافة المحفظة. تحقق من الاسم ثم حاول مرة أخرى.',
  );

  /// Wallet save failure copy.
  String get walletSaveFailed => _t(
    "Couldn't save the wallet. Try again.",
    'لم نتمكن من حفظ المحفظة. حاول مرة أخرى.',
  );

  /// Wallet deleted feedback.
  String get walletDeleted => _t('Wallet deleted', 'تم حذف المحفظة');

  // ------------------------------------------------------------------- Triage

  /// Triage sheet title.
  String get triageTitle => _t('Review transactions', 'تصنيف العمليات');

  /// Progress label, e.g. `1 of 3`.
  String triageProgress(int current, int total) =>
      _t('$current of $total', '$current من $total');

  /// Triage empty-state title.
  String get triageEmptyTitle => _t(
    'No transactions waiting for review',
    'لا توجد عمليات بانتظار التصنيف',
  );

  /// Triage empty-state guidance.
  String get triageEmptyMessage => _t(
    'When a capture needs your category, it appears here.',
    'عندما تحتاج عملية إلى اختيار فئة ستظهر هنا.',
  );

  /// Triage empty-state action.
  String get triageEmptyAction => _t('Open Finance', 'افتح قسم المال');

  /// Triage error title.
  String get triageErrorTitle => _t(
    "Couldn't load this transaction",
    'تعذر تحميل العملية',
  );

  /// Triage error guidance.
  String get triageErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Triage offline copy.
  String get triageOfflineBanner => _t(
    'Showing saved transactions — confirmations will send when online',
    'تُعرض عمليات محفوظة على جهازك — سنرسل تصنيفاتك عند عودة الاتصال',
  );

  /// Predicted bucket caption.
  String get predictedBucket => _t('Laya suggests', 'تقترح لايا');

  /// Bucket selector caption.
  String get bucketSelectorLabel => _t('Spending category', 'فئة الإنفاق');

  /// Merchant/counterparty label.
  String get partyLabel => _t(
    'Merchant / Counterparty',
    'التاجر / الطرف',
  );

  /// Confirm CTA.
  String get confirm => _t('Confirm', 'تأكيد');

  /// Close action.
  String get dismiss => _t('Close', 'إغلاق');

  /// Skip action (explicit button + swipe).
  String get skip => _t('Skip', 'تخطي');

  /// Hint shown when no category is selected yet.
  String get chooseCategoryHint =>
      _t('Choose a category to confirm', 'اختر فئة لتصنيف العملية');

  /// Impulse warning pill copy (calm, truthful).
  String get impulseWarning => _t(
    'Impulse purchase? Take a moment before confirming',
    'شراء اندفاعي؟ خذ لحظة قبل التأكيد',
  );

  /// Saved confirmation feedback.
  String get confirmed => _t('Confirmed', 'تم التصنيف');

  /// Offline queued confirmation feedback.
  String get savedOffline => _t(
    'Saved on your device — will send when online',
    'تم الحفظ على جهازك — سنرسلها عند عودة الاتصال',
  );

  /// Triage confirm failure copy.
  String get triageConfirmFailed => _t(
    "Couldn't save that category. Try again.",
    'تعذر حفظ الفئة. حاول مجددًا.',
  );

  /// Finish summary title.
  String get triageCompletedTitle => _t('All caught up', 'أنجزت كل شيء');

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
  String get triageReviewSummary => _t('By category', 'حسب الفئة');

  /// Finish summary action.
  String get triageDoneAction => _t('Back to Finance', 'العودة إلى المال');

  /// Keyboard shortcuts hint (desktop).
  String get triageKeyboardHint => _t(
    '1–5 choose category · Enter confirm · S skip · U undo',
    '1–5 اختيار الفئة · Enter تأكيد · S تخطي · U تراجع',
  );

  /// Unknown party fallback.
  String get unknownParty => _t('Unknown merchant', 'تاجر غير معروف');

  // ------------------------------------------------------------------- Wizard
  // Wizard + sandbox copy is owned by T-P5-07 / T-W2-04; values stay verbatim
  // so the off-limits wizard surface and its tests keep compiling/passing.

  /// Wizard screen title.
  String get wizardTitle => _t(
    'Set up iOS Shortcuts',
    'إعداد التسجيل التلقائي عبر اختصارات iOS',
  );

  /// Wizard intro copy.
  String get wizardIntro => _t(
    'Connect your Egyptian bank, InstaPay and Vodafone Cash alerts in a '
        'few taps.',
    'اربط رسائل بنكك وتنبيهات إنستاباي وفودافون كاش بخطوات بسيطة.',
  );

  /// Wizard source name fallback (metadata display names win when present).
  String sourceName(String type) => switch (type) {
    'apple_pay' => _t('Apple Pay Tap-to-Pay', 'الدفع عبر Apple Pay'),
    'banque_misr' => _t('Banque Misr', 'بنك مصر'),
    'cib' => _t('CIB', 'CIB'),
    'nbe' => _t('NBE', 'البنك الأهلي المصري'),
    'qnb' => _t('QNB Alahli', 'بنك QNB الأهلي'),
    'instapay' => _t('InstaPay', 'إنستاباي'),
    'vodafone_cash' => _t('Vodafone Cash', 'فودافون كاش'),
    _ => type,
  };

  /// Wizard source summary line.
  String sourceSummary(String type) => switch (type) {
    'apple_pay' => _t(
      'Personal Automation for NFC payments',
      'أتمتة شخصية للمدفوعات اللاتلامسية (NFC)',
    ),
    'banque_misr' => _t('Bank SMS alerts', 'رسائل البنك النصية'),
    'cib' => _t('Card and account SMS alerts', 'رسائل البطاقة والحساب'),
    'nbe' => _t('Bank SMS alerts', 'رسائل البنك النصية'),
    'qnb' => _t('Bank SMS alerts', 'رسائل البنك النصية'),
    'instapay' => _t('Transfer notifications', 'إشعارات التحويلات'),
    'vodafone_cash' => _t(
      'Wallet SMS notifications',
      'إشعارات محفظة فودافون كاش',
    ),
    _ => '',
  };

  /// Back-to-sources action.
  String get wizardAllSources => _t('Back to sources', 'العودة إلى المصادر');

  /// Back-to-automation action from the preview step.
  String get wizardBackToAutomation =>
      _t('Back to automation', 'العودة إلى الأتمتة');

  /// Step progress labels.
  String get wizardStepSource => _t('Source', 'المصدر');

  /// Step 2 label.
  String get wizardStepAutomation => _t('Automation', 'الأتمتة');

  /// Step 3 label.
  String get wizardStepTest => _t('Preview', 'المعاينة');

  /// Accessibility label for one progress step.
  String wizardStepSemantics(int step, int total, String label) => _t(
    'Step $step of $total: $label',
    'الخطوة $step من $total: $label',
  );

  /// Source list heading.
  String get wizardChooseSource => _t('Choose a source', 'اختر المصدر');

  /// Template metadata loading line.
  String get wizardLoadingTemplates => _t(
    'Loading template details…',
    'جارٍ تحميل تفاصيل القوالب…',
  );

  /// Template metadata failure title (bundled fallback stays visible).
  String get templatesErrorTitle => _t(
    "Couldn't refresh template details",
    'تعذر تحديث تفاصيل القوالب',
  );

  /// Template metadata failure guidance.
  String get templatesErrorMessage => _t(
    'Showing the bundled setup details. Check your connection and try again.',
    'تُعرض تفاصيل القوالب المضمّنة. تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Step list heading.
  String get wizardStepsTitle =>
      _t('Personal Automation steps', 'خطوات الأتمتة الشخصية');

  /// Numbered wizard instruction for the given source/step index.
  List<String> wizardSteps(String type) {
    if (type == 'apple_pay') {
      return [
        _t(
          'Open the Shortcuts app → Automation tab → New Automation → NFC.',
          'افتح تطبيق الاختصارات ← تبويب الأتمتة ← أتمتة جديدة ← NFC.',
        ),
        _t(
          'Choose Run Immediately and turn off Ask Before Running.',
          'اختر «التشغيل الفوري» وأوقف «السؤال قبل التشغيل».',
        ),
        _t(
          'Add the “Capture Wallet Transaction” action (records the wallet '
              'transaction).',
          'أضف إجراء «Capture Wallet Transaction» (تسجيل عملية المحفظة).',
        ),
        _t(
          'Return here and tap Analyze message to preview the result.',
          'ارجع إلى هنا واضغط «تحليل الرسالة» لمعاينة النتيجة.',
        ),
      ];
    }
    return [
      _t(
        'Open the Shortcuts app → Automation tab → New Automation → '
            '“Message received”.',
        'افتح تطبيق الاختصارات ← تبويب الأتمتة ← أتمتة جديدة ← '
            '«عند استلام رسالة».',
      ),
      _t(
        'Set the sender filter to this source’s sender ID (shown in the '
            'source card above).',
        'اضبط عامل التصفية على معرّف المرسل الخاص بهذه الجهة '
            '(يظهر في بطاقة المصدر).',
      ),
      _t(
        'Choose Run Immediately and turn off Ask Before Running.',
        'اختر «التشغيل الفوري» وأوقف «السؤال قبل التشغيل».',
      ),
      _t(
        'Add the “Capture Bank SMS” action (records the bank message), then '
            'wire its Message Text field to the incoming message content.',
        'أضف إجراء «Capture Bank SMS» (تسجيل رسالة البنك) ثم اربط حقل '
            '«نص الرسالة» (Message Text) بنص الرسالة الواردة.',
      ),
      _t(
        'Return here and tap Analyze message to preview the result.',
        'ارجع إلى هنا واضغط «تحليل الرسالة» لمعاينة النتيجة.',
      ),
    ];
  }

  /// Sender IDs section label.
  String get wizardSenderIdsTitle => _t('Sender IDs', 'معرّفات المرسل');

  /// Sender IDs helper.
  String get wizardSenderHint => _t(
    'Use these in the message automation’s sender filter.',
    'استخدمها في عامل تصفية المرسل ضمن أتمتة الرسائل.',
  );

  /// Trigger keywords section label.
  String get wizardKeywordsTitle =>
      _t('Message keywords', 'كلمات الرسالة المفتاحية');

  /// Apple Pay no-template explanation.
  String get wizardApplePayExplanation => _t(
    'Apple Pay needs no template. Create the NFC automation, then add the '
        'Capture Wallet Transaction action.',
    'لا يحتاج Apple Pay إلى قالب. أنشئ أتمتة NFC ثم أضف إجراء '
        'Capture Wallet Transaction.',
  );

  /// Template share card title.
  String get wizardTemplateTitle => _t('Shortcut template', 'قالب الاختصار');

  /// Template share card body (honest: JSON configuration, not .shortcut).
  String get wizardTemplateBody => _t(
    'The template is a JSON configuration with this source’s sender IDs and '
        'trigger keywords. Share it to Files so it stays with your notes while '
        'you build the automation.',
    'القالب ملف إعدادات JSON يحتوي معرّفات مرسل هذه الجهة وكلماتها '
        'المفتاحية. شاركه إلى الملفات ليبقى مع ملاحظاتك أثناء إنشاء الأتمتة.',
  );

  /// 1-tap template share button.
  String get shareTemplate => _t('Share template', 'مشاركة القالب');

  /// Template share button label while the host call is in flight.
  String get sharingTemplate =>
      _t('Opening share sheet…', 'جارٍ فتح قائمة المشاركة…');

  /// Template shared feedback with the shared file name (bidi-isolated).
  String templateShared(String name) => _t(
    'Opened share options for \u2068$name\u2069',
    'فُتحت خيارات المشاركة لملف \u2068$name\u2069',
  );

  /// Template share failure copy.
  String get templateShareFailed => _t(
    "Couldn't open the share sheet on this device. Try again after updating "
        'the app.',
    'تعذر فتح قائمة المشاركة على هذا الجهاز. جرّب مرة أخرى بعد تحديث التطبيق.',
  );

  /// Template share retry label.
  String get templateShareRetry =>
      _t('Try sharing again', 'إعادة محاولة المشاركة');

  /// Continue to the parser preview step.
  String get wizardContinueToPreview =>
      _t('Continue to preview', 'المتابعة إلى المعاينة');

  /// Desktop side explanation title.
  String get wizardSideTitle => _t('Before you start', 'قبل أن تبدأ');

  /// Desktop side explanation bullet 1.
  String get wizardSideBullet1 =>
      _t('An iPhone with the Shortcuts app', 'iPhone عليه تطبيق الاختصارات');

  /// Desktop side explanation bullet 2.
  String get wizardSideBullet2 => _t(
    'Bank or wallet SMS alerts enabled',
    'تنبيهات الرسائل النصية مفعّلة من البنك أو المحفظة',
  );

  /// Desktop side explanation bullet 3.
  String get wizardSideBullet3 => _t(
    'A few minutes to create one automation per source',
    'بضع دقائق لإنشاء أتمتة واحدة لكل مصدر',
  );

  /// Platform gate title (non-iOS).
  String get wizardUnavailableTitle => _t(
    'Automatic capture is available on iPhone',
    'التسجيل التلقائي متاح على iPhone',
  );

  /// Platform gate explanation (non-iOS, no iOS steps).
  String get wizardUnavailableMessage => _t(
    'Bank and wallet SMS capture uses iOS Shortcuts, which only runs on '
        'iPhone. On this device, you can add expenses manually from Finance.',
    'يعتمد التسجيل التلقائي لرسائل البنك والمحافظ على اختصارات iOS، وهي '
        'متاحة على iPhone فقط. على هذا الجهاز، يمكنك إضافة المصروفات يدويًا '
        'من شاشة المال.',
  );

  /// Platform gate alternatives heading.
  String get wizardUnavailableAlternativeTitle =>
      _t('What works on this device', 'ما المتاح على هذا الجهاز');

  /// Platform gate alternatives body.
  String get wizardUnavailableAlternative => _t(
    'Log expenses and transfers manually from Finance. They sync to all your '
        'devices.',
    'سجّل المصروفات والتحويلات يدويًا من شاشة المال، وستتزامن مع كل أجهزتك.',
  );

  /// Entry card title.
  String get wizardEntryTitle => _t('Automatic capture', 'التسجيل التلقائي');

  /// Entry card subtitle when iOS Shortcuts is supported.
  String get wizardEntrySubtitleIos => _t(
    'Set up automatic capture with iOS Shortcuts',
    'فعّل التسجيل التلقائي عبر اختصارات iOS',
  );

  /// Entry card subtitle on non-iOS platforms.
  String get wizardEntrySubtitleUnavailable => _t(
    'Available on iPhone — tap to learn what works here',
    'متاح على iPhone — اضغط لمعرفة البديل',
  );

  /// Sandbox box title.
  String get sandboxTitle => _t('Preview SMS parser', 'معاينة محلل الرسائل');

  /// Sandbox helper text (shown once).
  String get sandboxHint => _t(
    'Paste an Arabic or English bank, InstaPay or Vodafone Cash SMS.',
    'الصق رسالة من البنك أو إنستاباي أو فودافون كاش (بالعربية أو الإنجليزية).',
  );

  /// Truthful dry-run note.
  String get sandboxDryRunNote => _t(
    'Preview only — nothing is added to your transactions.',
    'معاينة فقط — لا نضيف شيئًا إلى سجل عملياتك.',
  );

  /// Sandbox text field label.
  String get sandboxFieldLabel => _t(
    'Bank or wallet SMS',
    'رسالة البنك أو المحفظة',
  );

  /// Sandbox text field example placeholder.
  String get sandboxHintExample => _t(
    'e.g. Debited EGP 450.00 from your card at Zayed Coffee',
    'مثال: تم خصم مبلغ 450 جنيه من بطاقتك لدى Zayed Coffee',
  );

  /// Sandbox test button.
  String get sandboxTest => _t('Analyze message', 'تحليل الرسالة');

  /// Sandbox testing line.
  String get sandboxTesting => _t('Analyzing message…', 'جارٍ تحليل الرسالة…');

  /// Empty input validation title.
  String get sandboxEmptyTitle => _t('Add a message first', 'أضف رسالة أولًا');

  /// Empty input validation guidance.
  String get sandboxEmptyMessage => _t(
    'Paste a bank or wallet SMS, then tap Analyze message.',
    'الصق رسالة من البنك أو المحفظة ثم اضغط «تحليل الرسالة».',
  );

  /// Sandbox amount label.
  String get sandboxAmountLabel => _t('Amount', 'المبلغ');

  /// Sandbox direction label (debit).
  String get sandboxDirectionDebit => _t('Expense', 'مصروف');

  /// Sandbox direction label (credit).
  String get sandboxDirectionCredit => _t('Income', 'دخل');

  /// Sandbox merchant label.
  String get sandboxMerchantLabel => _t('Merchant', 'التاجر');

  /// Sandbox counterparty label.
  String get sandboxCounterpartyLabel => _t('Counterparty', 'الجهة');

  /// Sandbox institution label.
  String get sandboxInstitutionLabel => _t('Institution', 'الجهة المصرفية');

  /// Sandbox wallet guess label.
  String get sandboxAccountLabel => _t('Wallet guess', 'المحفظة المتوقعة');

  /// Wallet fallback when none matched (never "Needs Review").
  String get sandboxAccountUnmatched =>
      _t('Not matched to a wallet', 'غير محددة');

  /// Sandbox predicted category label.
  String get sandboxBucketLabel => _t('Predicted category', 'التصنيف المتوقع');

  /// Predicted category fallback.
  String get sandboxUnclassified => _t('Needs a category', 'بحاجة إلى تصنيف');

  /// Server rejected the message as unparseable title.
  String get sandboxUnparseableTitle => _t(
    'Couldn’t parse this message',
    'تعذر تحليل هذه الرسالة',
  );

  /// Server rejected the message as unparseable guidance.
  String get sandboxUnparseableMessage => _t(
    'Make sure the message includes an amount, a currency and a word like '
        '“debit” or “transfer”, then try again.',
    'تأكد أن الرسالة تحتوي على مبلغ وعملة وكلمة مثل «خصم» أو «تحويل»، ثم حاول '
        'مرة أخرى.',
  );

  /// Sandbox generic failure title.
  String get sandboxFailedTitle => _t(
    'Couldn’t analyze this message right now',
    'تعذر تحليل الرسالة الآن',
  );

  /// Sandbox generic failure guidance.
  String get sandboxFailedMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Sandbox offline copy.
  String get sandboxOffline => _t(
    "No internet connection — try again when you're back online.",
    'لا يوجد اتصال بالإنترنت — حاول مرة أخرى عند عودة الاتصال.',
  );
}
