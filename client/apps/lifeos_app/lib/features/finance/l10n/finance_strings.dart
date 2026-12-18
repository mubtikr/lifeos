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
