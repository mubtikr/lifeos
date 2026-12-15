/// Feature-local bilingual copy for the Finance feature (EN/AR).
///
/// Kept inside `lib/features/finance/` so the TASK-204B Allowed PR Scope stays
/// exact (the shared `lib/l10n/*.arb` files belong to other tasks) — the same
/// convention as `focus_shield_strings.dart` and `menubar_strings.dart`
/// (Doc 01 §8-11).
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

  /// Screen title.
  String get title => _t('Finance', 'المال');

  /// Shared calm retry label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared loading line.
  String get loading => _t('Loading your money…', 'جارٍ تحميل أموالك…');

  /// Offline/Cached indicator copy.
  String get offlineBanner => _t(
    'Showing cached data — will sync when online',
    'تُعرض بيانات محفوظة — ستتزامن عند الاتصال',
  );

  /// Fallback label when a field is unknown.
  String get needsReview => _t('Needs Review', 'يحتاج مراجعة');

  /// Amount field label.
  String get amountLabel => _t('Amount', 'المبلغ');

  /// Wallet field label.
  String get walletLabel => _t('Wallet', 'المحفظة');

  /// Bucket display label.
  String bucketLabel(IntentBucket bucket) => switch (bucket) {
    IntentBucket.essentialNeed => _t('Essential Needs', 'احتياجات أساسية'),
    IntentBucket.businessInvestment => _t(
      'Business Investment',
      'استثمار في العمل',
    ),
    IntentBucket.selfGrowth => _t('Self-Growth', 'تطور ذاتي'),
    IntentBucket.charityFamily => _t('Charity & Family', 'صدقة وعائلة'),
    IntentBucket.lifestyleWant => _t('Lifestyle & Wants', 'نمط حياة ورغبات'),
    IntentBucket.internalTransfer => _t('Internal Transfer', 'تحويل داخلي'),
    IntentBucket.debtReimbursable => _t('Receivable', 'مبلغ مستحق'),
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
    'أضف أول محفظة لترى أموالك بنظرة.',
  );

  /// Add-wallet CTA.
  String get addWallet => _t('Add wallet', 'أضف محفظة');

  /// Dashboard error title.
  String get dashboardErrorTitle => _t(
    "Couldn't load your finance view",
    'تعذر تحميل نظرة المال',
  );

  /// Dashboard error guidance.
  String get dashboardErrorMessage => _t(
    'Check your connection and try again.',
    'تحقق من اتصالك ثم أعد المحاولة.',
  );

  /// Wallets section title.
  String get walletsTitle => _t('Wallets', 'المحافظ');

  /// Intent ring section title.
  String get intentRingTitle => _t('Intent buckets', 'سلال النية');

  /// Accessibility summary for the ring chart.
  String intentRingSemantics(String parts) => _t(
    'Spending by intent bucket: $parts',
    'الإنفاق حسب سلة النية: $parts',
  );

  /// Cashflow vs runway section title.
  String get cashflowTitle => _t(
    'Monthly Cashflow vs. Business Runway',
    'التدفق الشهري مقابل مدرج الأعمال',
  );

  /// Income row label.
  String get cashflowIncome => _t('Income', 'الدخل');

  /// Spending row label.
  String get cashflowExpense => _t('Spending', 'الإنفاق');

  /// Runway row label.
  String get runwayLabel => _t('Runway', 'المدرج');

  /// Runway months value, e.g. `9.5 months`.
  String runwayMonths(String months) => _t('$months months', '$months شهر');

  /// Runway unavailable copy.
  String get runwayNoData => _t(
    'Add a few essential transactions to estimate runway',
    'أضف بعض العمليات الأساسية لتقدير المدرج',
  );

  /// Recurring bills section title.
  String get billsTitle => _t('Recurring bills', 'الفواتير المتكررة');

  /// Recurring bills empty copy.
  String get billsEmpty => _t(
    'No bills due in the next 72 hours',
    'لا فواتير مستحقة خلال 72 ساعة القادمة',
  );

  /// Bill due-in copy.
  String billDueIn(int hours) => _t('Due in $hours h', 'تستحق خلال $hours س');

  /// Overdue bill copy.
  String get billOverdue => _t('Overdue', 'متأخرة');

  /// Search field hint.
  String get searchHint => _t(
    'Search merchant, counterparty…',
    'ابحث عن تاجر أو طرف…',
  );

  /// Empty search results title.
  String get searchEmptyTitle => _t(
    'No matching transactions',
    'لا عمليات مطابقة',
  );

  /// Empty search results guidance.
  String get searchEmptyMessage => _t(
    'Try another name or clear the search.',
    'جرّب اسمًا آخر أو امسح البحث.',
  );

  /// Transactions section title.
  String get transactionsTitle => _t('Transactions', 'العمليات');

  /// No transactions copy.
  String get transactionsEmptyTitle => _t(
    'No transactions yet',
    'لا عمليات بعد',
  );

  /// No transactions guidance.
  String get transactionsEmptyMessage => _t(
    'Capture an SMS or add an expense to see it here.',
    'التقط رسالة نصية أو أضف مصروفًا لتظهر هنا.',
  );

  /// Quick manual entry button.
  String get manualEntry => _t('Log expense', 'سجّل مصروفًا');

  /// Quick manual entry sheet title.
  String get manualEntryTitle => _t('Quick expense', 'مصروف سريع');

  /// Quick manual entry hint.
  String get manualEntryHint => _t('e.g. 50 taxi cash', 'مثال: 50 تاكسي كاش');

  /// Quick manual entry submit.
  String get manualEntrySubmit => _t('Add expense', 'أضف المصروف');

  /// Quick manual entry failure copy.
  String get manualEntryFailed => _t(
    "Couldn't save that expense. Try again.",
    'تعذر حفظ المصروف. حاول مجددًا.',
  );

  /// New wallet sheet title.
  String get newWalletTitle => _t('New wallet', 'محفظة جديدة');

  /// Wallet name field hint.
  String get walletNameHint => _t('Wallet name', 'اسم المحفظة');

  /// Cash wallet type label.
  String get walletTypeCash => _t('Cash', 'نقدي');

  /// Bank wallet type label.
  String get walletTypeBank => _t('Bank', 'بنك');

  /// Wallet-type mobile wallet label.
  String get walletTypeWallet => _t('Mobile wallet', 'محفظة موبايل');

  /// Wallet create failure copy.
  String get walletCreateFailed => _t(
    "Couldn't add that wallet. Try again.",
    'تعذرت إضافة المحفظة. حاول مجددًا.',
  );

  // ------------------------------------------------------------------- Triage

  /// Triage sheet title.
  String get triageTitle => _t('Confirm transaction', 'تأكيد العملية');

  /// Triage empty-state title.
  String get triageEmptyTitle => _t(
    'No transactions waiting for review',
    'لا توجد عمليات بانتظار المراجعة',
  );

  /// Triage empty-state guidance.
  String get triageEmptyMessage => _t(
    'When a capture needs your intent, it appears here.',
    'عندما تحتاج عملية إلى تأكيد نيتك ستظهر هنا.',
  );

  /// Triage empty-state action.
  String get triageEmptyAction => _t('Open Finance', 'افتح المال');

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
    'Showing cached triage — will sync when online',
    'تُعرض مراجعات محفوظة — ستتزامن عند الاتصال',
  );

  /// Predicted bucket caption.
  String get predictedBucket => _t('Laya suggests', 'تقترح لايا');

  /// Bucket selector caption.
  String get bucketSelectorLabel => _t('Intent bucket', 'سلة النية');

  /// Merchant/counterparty label.
  String get partyLabel => _t(
    'Merchant / Counterparty',
    'التاجر / الطرف',
  );

  /// Optional note hint.
  String get noteHint => _t('Optional note', 'ملاحظة اختيارية');

  /// Confirm CTA.
  String get confirm => _t('Confirm', 'تأكيد');

  /// Dismiss action.
  String get dismiss => _t('Not now', 'ليس الآن');

  /// Impulse warning pill copy.
  String get impulseWarning => _t(
    'Impulse check — pause before spending',
    'تنبيه اندفاع — توقف قبل الإنفاق',
  );

  /// Saved confirmation feedback.
  String get confirmed => _t('Confirmed', 'تم التأكيد');

  /// Unknown party fallback.
  String get unknownParty => _t('Unknown merchant', 'تاجر غير معروف');

  // ------------------------------------------------------------------- Wizard

  /// Wizard screen title.
  String get wizardTitle => _t(
    'Set up iOS Shortcuts',
    'إعداد اختصارات iOS',
  );

  /// Wizard intro copy.
  String get wizardIntro => _t(
    'Connect your Egyptian bank, InstaPay and Vodafone Cash alerts in a '
        'few taps.',
    'اربط تنبيهات بنكك وأنستاباي وفودافون كاش بخطوات قليلة.',
  );

  /// Wizard source name.
  String sourceName(String type) => switch (type) {
    'apple_pay' => _t('Apple Pay Tap-to-Pay', 'الدفع عبر Apple Pay'),
    'banque_misr' => _t('Banque Misr', 'بنك مصر'),
    'cib' => _t('CIB', 'CIB'),
    'nbe' => _t('NBE', 'البنك الأهلي المصري'),
    'instapay' => _t('InstaPay', 'إنستاباي'),
    'vodafone_cash' => _t('Vodafone Cash', 'فودافون كاش'),
    _ => type,
  };

  /// Wizard source summary line.
  String sourceSummary(String type) => switch (type) {
    'apple_pay' => _t(
      'Personal Automation for NFC payments',
      'أتمتة شخصية لمدفوعات NFC',
    ),
    'banque_misr' => _t('Bank SMS alerts', 'تنبيهات رسائل البنك'),
    'cib' => _t('Card and account SMS alerts', 'تنبيهات البطاقة والحساب'),
    'nbe' => _t('Bank SMS alerts', 'تنبيهات رسائل البنك'),
    'instapay' => _t('Transfer notifications', 'إشعارات التحويلات'),
    'vodafone_cash' => _t(
      'Wallet SMS notifications',
      'إشعارات محفظة فودافون كاش',
    ),
    _ => '',
  };

  /// Back-to-sources action.
  String get wizardAllSources => _t('All sources', 'كل المصادر');

  /// Step list heading.
  String get wizardStepsTitle =>
      _t('Personal Automation steps', 'خطوات الأتمتة الشخصية');

  /// Numbered wizard instruction for the given source/step index.
  List<String> wizardSteps(String type) {
    final isApplePay = type == 'apple_pay';
    if (isApplePay) {
      return [
        _t(
          'Open Shortcuts → Automation → New Automation → NFC.',
          'افتح الاختصارات ← الأتمتة ← أتمتة جديدة ← NFC.',
        ),
        _t(
          'Choose Run Immediately and disable Ask Before Running.',
          'اختر التشغيل الفوري وأوقف السؤال قبل التشغيل.',
        ),
        _t(
          'Add the Capture Wallet Transaction action.',
          'أضف إجراء Capture Wallet Transaction.',
        ),
        _t(
          'Return here and tap Test SMS Parser to preview parsing.',
          'عد إلى هنا واضغط اختبار محلل الرسائل لمعاينة التحليل.',
        ),
      ];
    }
    return [
      _t(
        'Open Shortcuts → Automation → New Automation → Message received.',
        'افتح الاختصارات ← الأتمتة ← أتمتة جديدة ← عند استلام رسالة.',
      ),
      _t(
        'Set the sender filter to this source’s sender ID.',
        'اضبط مرشح المرسل على رقم مرسل هذه الجهة.',
      ),
      _t(
        'Choose Run Immediately and disable Ask Before Running.',
        'اختر التشغيل الفوري وأوقف السؤال قبل التشغيل.',
      ),
      _t(
        'Add the Capture Bank SMS action and wire Message Text to the '
            'message content.',
        'أضف إجراء Capture Bank SMS واربط نص الرسالة بمحتوى الرسالة.',
      ),
      _t(
        'Return here and tap Test SMS Parser to preview parsing.',
        'عد إلى هنا واضغط اختبار محلل الرسائل لمعاينة التحليل.',
      ),
    ];
  }

  /// 1-tap template download button.
  String get downloadTemplate => _t('Download template', 'تنزيل القالب');

  /// Download success copy with the exported file name.
  String downloadDone(String name) =>
      _t('Template saved: $name', 'تم حفظ القالب: $name');

  /// Download failure copy.
  String get downloadFailed => _t(
    "Couldn't export the template on this device.",
    'تعذر تصدير القالب على هذا الجهاز.',
  );

  /// Sandbox box title.
  String get sandboxTitle => _t('Test SMS Parser', 'اختبار محلل الرسائل');

  /// Sandbox empty/idle hint.
  String get sandboxHint => _t(
    'Paste an Arabic or English bank, InstaPay or Vodafone Cash SMS.',
    'الصق رسالة بنك أو إنستاباي أو فودافون كاش بالعربية أو الإنجليزية.',
  );

  /// Sandbox test button.
  String get sandboxTest => _t('Test', 'اختبر');

  /// Sandbox testing line.
  String get sandboxTesting => _t('Testing…', 'جارٍ الاختبار…');

  /// Sandbox predicted bucket label.
  String get sandboxBucketLabel => _t('Predicted bucket', 'السلة المتوقعة');

  /// Sandbox replay chip.
  String get sandboxAlreadyCaptured =>
      _t('Already captured', 'تم التقاطها مسبقًا');

  /// Sandbox parse failure title.
  String get sandboxFailedTitle => _t(
    "Couldn't parse that message",
    'تعذر تحليل الرسالة',
  );

  /// Sandbox parse failure guidance.
  String get sandboxFailedMessage => _t(
    'Check the text and try again, or confirm your connection.',
    'تحقق من النص وحاول مجددًا أو تأكد من اتصالك.',
  );

  /// Sandbox offline copy.
  String get sandboxOffline => _t(
    "You're offline — try again when connected",
    'أنت غير متصل — حاول مجددًا عند الاتصال',
  );
}
