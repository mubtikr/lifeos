/// Feature-local bilingual copy for the Finance Assets sub-tab (EN/AR).
library;

import 'package:flutter/widgets.dart';

/// Exact Assets & Net Worth copy in both supported languages.
class AssetsStrings {
  const AssetsStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory AssetsStrings.of(BuildContext context) => AssetsStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Direct construction for pure copy tests.
  const AssetsStrings.forLanguage({required this.isArabic});

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  String _arCount(int count, String one, String two, String few, String many) {
    if (count == 1) return one;
    if (count == 2) return two;
    final mod = count % 100;
    if (mod >= 3 && mod <= 10) return few;
    return many;
  }

  // ------------------------------------------------------------- Navigation

  /// Finance overview segment label.
  String get sectionOverview => _t('Overview', 'نظرة عامة');

  /// Assets & Net Worth segment label.
  String get sectionAssets => _t('Assets & Net Worth', 'الأصول وصافي الثروة');

  /// Section heading.
  String get title => toAssetsTitle;

  /// Heading used in the tab and section header.
  String get toAssetsTitle => _t('Assets & Net Worth', 'الأصول وصافي الثروة');

  // ----------------------------------------------------------------- Shared

  /// Shared retry label.
  String get retry => _t('Try again', 'أعد المحاولة');

  /// Shared cancel label.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Shared save label.
  String get save => _t('Save', 'احفظ');

  /// Shared close label.
  String get close => _t('Close', 'إغلاق');

  /// Loading face copy.
  String get loading => _t('Loading your assets…', 'جارٍ تحميل أصولك…');

  /// Offline banner copy.
  String get offlineBanner => _t(
    'You are offline — showing your last saved snapshot.',
    'أنت بلا اتصال — تُعرض آخر نسخة محفوظة.',
  );

  /// Error title.
  String get errorTitle => _t('Couldn’t load your assets', 'تعذّر تحميل أصولك');

  /// Error message.
  String get errorMessage => _t(
    'Check your connection and try again. Your data is safe.',
    'تحقق من اتصالك ثم أعد المحاولة. بياناتك في أمان.',
  );

  /// Empty title.
  String get emptyTitle =>
      _t('No assets tracked yet', 'لا توجد أصول متتبعة بعد');

  /// Empty message.
  String get emptyMessage => _t(
    'Add a vehicle, property, device or investment to see your true net '
        'worth and live market value.',
    'أضف مركبة أو عقاراً أو جهازاً أو استثماراً لترى صافي ثروتك الحقيقي '
        'وقيمته السوقية الحالية.',
  );

  // ------------------------------------------------------------ Allocation

  /// Allocation card title.
  String get allocationTitle => _t('Net Worth Allocation', 'توزيع صافي الثروة');

  /// Total net-worth label.
  String get totalNetWorth => _t('Total Net Worth', 'إجمالي صافي الثروة');

  /// Liquid cash slice.
  String get liquidCash => _t('Liquid Cash', 'النقد السائل');

  /// Business runway slice.
  String get businessRunway => _t('Business Runway', 'مدة تغطية المصاريف');

  /// Appreciating assets slice.
  String get appreciatingAssets => _t('Appreciating Assets', 'أصول مُنمّية');

  /// Depreciating assets slice.
  String get depreciatingAssets => _t('Depreciating Assets', 'أصول مستهلكة');

  /// Ring screen-reader summary.
  String allocationSemantics(String parts) =>
      _t('Net worth allocation: $parts', 'توزيع صافي الثروة: $parts');

  // ---------------------------------------------------------------- Assets

  /// Assets list title.
  String get assetsTitle => _t('Your Assets', 'أصولك');

  /// Add-asset CTA.
  String get addAsset => _t('Add Asset', 'أضف أصلاً');

  /// Asset class display label.
  String assetClassLabel(String wire) => switch (wire) {
    'vehicle' => _t('Vehicle', 'مركبة'),
    'real_estate' => _t('Real Estate', 'عقار'),
    'hardware' => _t('Hardware', 'جهاز'),
    'investments' => _t('Investments', 'استثمار'),
    'digital_ip' => _t('Digital IP', 'ملكية رقمية'),
    _ => _t('Asset', 'أصل'),
  };

  /// Asset behavior display label.
  String behaviorLabel(String wire) => switch (wire) {
    'appreciating' => _t('Appreciating', 'مُنمٍ'),
    'income_producing' => _t('Income Producing', 'مدرّ للدخل'),
    'depreciating' => _t('Depreciating', 'مستهلك'),
    _ => _t('Asset', 'أصل'),
  };

  /// Live band title.
  String get liveBandTitle => _t('Live Market Band', 'نطاق السوق الحالي');

  /// Low end label.
  String get lowLabel => _t('Low', 'منخفض');

  /// Median label.
  String get medianLabel => _t('Median', 'متوسط');

  /// High end label.
  String get highLabel => _t('High', 'مرتفع');

  /// Source pills label.
  String get sourcesLabel => _t('Sources', 'المصادر');

  /// Human label for a listing source URL.
  String sourceLabel(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('dubizzle')) return _t('Dubizzle', 'دوبيزل');
    if (lower.contains('facebook')) return _t('FB Marketplace', 'فيسبوك ماركت');
    final uri = Uri.tryParse(url);
    return uri != null && uri.host.isNotEmpty
        ? uri.host
        : _t('Listing', 'إعلان');
  }

  /// Source pill semantics label.
  String openSourceTooltip(String source) =>
      _t('Open $source listing', 'افتح إعلان $source');

  /// No valuation yet copy.
  String get noValuation =>
      _t('Live band not refreshed yet', 'لم يُحدَّث نطاق السوق بعد');

  /// Monthly TCO label.
  String get monthlyTco => _t('Monthly TCO', 'التكلفة الشهرية للتشغيل');

  /// Next maintenance label.
  String get nextMaintenance => _t('Next maintenance', 'الصيانة القادمة');

  /// No maintenance copy.
  String get noMaintenance =>
      _t('No maintenance scheduled', 'لا توجد صيانة مجدولة');

  /// Refresh live value action.
  String get refreshValue => _t('Refresh live value', 'حدّث القيمة الحالية');

  /// Linking expenses action.
  String get linkExpenses =>
      _t('Link recent expenses', 'اربط المصاريف الأخيرة');

  /// Expenses linked success message.
  String expensesLinked(int count) {
    final en = count == 1
        ? 'Linked 1 expense to TCO'
        : 'Linked $count expenses to TCO';
    final ar =
        '$count ${_arCount(count, 'مصروف', 'مصروفان', 'مصاريف', 'مصروفاً')}';
    return isArabic ? 'ربطنا $ar بالتكلفة الشهرية' : en;
  }

  /// Live band refreshed success message.
  String get valuationRefreshed =>
      _t('Live market band updated', 'حدّثنا نطاق السوق الحالي');

  /// Money-Pit alert title.
  String get moneyPitTitle => _t('Money Pit alert', 'تنبيه بئر المصاريف');

  /// Money-Pit alert body.
  String moneyPitBody(String ratio, String threshold) => _t(
    'Repairs are $ratio% of live value — above the $threshold% guardrail.',
    'الإصلاحات $ratio% من القيمة الحالية — أعلى من حد $threshold%.',
  );

  /// Valuation cooldown error.
  String get valuationCooldown => _t(
    'A valuation was refreshed recently. Try again in a few days.',
    'حدّثنا التقييم مؤخراً. أعد المحاولة بعد بضعة أيام.',
  );

  /// Valuation provider unavailable error.
  String get valuationUnavailable => _t(
    'Market valuation isn’t configured on the server yet.',
    'تقييم السوق غير مهيّأ على الخادم بعد.',
  );

  /// Generic action failed message.
  String get actionFailed => _t(
    'Couldn’t complete that action. Try again.',
    'تعذّر إتمام الإجراء. أعد المحاولة.',
  );

  // ----------------------------------------------------------------- Goals

  /// Goals list title.
  String get goalsTitle => _t('Upgrade Goals', 'أهداف الترقية');

  /// Add-goal CTA.
  String get addGoal => _t('New Upgrade Goal', 'هدف ترقية جديد');

  /// Empty goals prompt.
  String get goalsEmpty => _t(
    'Plan an upgrade to see its safety guardrails before you buy.',
    'خطّط للترقية لترى حواجز الأمان قبل الشراء.',
  );

  /// Goal target label.
  String get targetPrice => _t('Target', 'الهدف');

  /// READY verdict label.
  String get verdictReady => _t('Ready to buy', 'جاهز للشراء');

  /// BLOCKED_OVEREXTENDED verdict label.
  String get verdictBlocked =>
      _t('Blocked — Overextended', 'متوقف — تجاوز القدرة');

  /// Guardrail meter title.
  String get guardrailTitle =>
      _t('Safety Guardrail Meter', 'مقياس حواجز الأمان');

  /// Cash floor check label.
  String get cashFloorLabel => _t('6-month cash floor', 'حد نقد 6 أشهر');

  /// Net-worth cap check label.
  String get netWorthCapLabel =>
      _t('Single-asset net-worth cap', 'سقف الأصل من صافي الثروة');

  /// Income burden check label.
  String get incomeBurdenLabel =>
      _t('Monthly TCO vs income', 'التكلفة الشهرية مقابل الدخل');

  /// Trade-in gap label.
  String get tradeInGapLabel => _t('Trade-in swap gap', 'فجوة الاستبدال');

  /// Safe-to-buy label.
  String get safeToBuyLabel => _t('Safe-to-buy', 'الشراء الآمن');

  /// Pass text.
  String get gatePass => _t('Within limit', 'ضمن الحد');

  /// Fail text.
  String get gateFail => _t('Over limit', 'يتجاوز الحد');

  /// Cash floor detail.
  String cashFloorDetail(String postPurchase, String floor) => _t(
    'After purchase $postPurchase EGP vs $floor EGP floor',
    'بعد الشراء $postPurchase ج.م مقابل حد $floor ج.م',
  );

  /// Net-worth cap detail.
  String netWorthCapDetail(String share, String cap) => _t(
    '$share% of net worth vs max $cap%',
    '$share% من صافي الثروة مقابل حد $cap%',
  );

  /// Income burden detail.
  String incomeBurdenDetail(String burden, String cap) => _t(
    '$burden% of income vs max $cap%',
    '$burden% من الدخل مقابل حد $cap%',
  );

  /// Trade-in gap detail.
  String tradeInGapDetail(
    String target,
    String resale,
    String buffer,
    String gap,
  ) => _t(
    'Target $target − resale $resale + $buffer% buffer = $gap EGP',
    'الهدف $target − القيمة الحالية $resale + احتياطي $buffer% = $gap ج.م',
  );

  /// No trade-in message.
  String get noTradeIn => _t(
    'No trade-in asset selected for this goal.',
    'لم يُحدد أصل للاستبدال في هذا الهدف.',
  );

  /// Projected safe date.
  String safeToBuyProjected(String date) =>
      _t('Projected $date', 'متوقع في $date');

  /// Ready now copy.
  String get safeToBuyNow => _t('You can buy now', 'يمكنك الشراء الآن');

  /// Safe-to-buy target thresholds.
  String safeToBuyTargets(
    String netWorth,
    String liquid,
    String income,
  ) => _t(
    'Targets: net worth $netWorth EGP · liquid $liquid EGP · '
        'income $income EGP',
    'المستهدفات: صافي الثروة $netWorth ج.م · النقد $liquid ج.م · '
        'الدخل $income ج.م',
  );

  // ------------------------------------------------------------ Add Asset

  /// Asset form title.
  String get addAssetTitle => _t('Add a tangible asset', 'أضف أصلاً ملموساً');

  /// Asset class field label.
  String get assetClassField => _t('Asset class', 'نوع الأصل');

  /// Make field label.
  String get makeField => _t('Make / issuer', 'الجهة المصنّعة / المُصدِرة');

  /// Model field label.
  String get modelField => _t('Model / title', 'الطراز / العنوان');

  /// Year field label.
  String get yearField => _t('Year', 'السنة');

  /// Purchase price field label.
  String get purchasePriceField =>
      _t('Purchase price (EGP)', 'سعر الشراء (ج.م)');

  /// Asset saved message.
  String get assetSaved =>
      _t('Asset added to your net worth', 'أضفنا الأصل إلى صافي ثروتك');

  /// Asset save failed message.
  String get assetSaveFailed => _t(
    'Couldn’t add the asset. Check the details and try again.',
    'تعذّر إضافة الأصل. راجع البيانات وأعد المحاولة.',
  );

  /// Make required validation.
  String get makeRequired =>
      _t('Enter a make or issuer', 'أدخل الجهة المصنّعة');

  /// Model required validation.
  String get modelRequired =>
      _t('Enter a model or title', 'أدخل الطراز أو العنوان');

  /// Invalid number validation.
  String get invalidNumber => _t('Enter a valid number', 'أدخل رقماً صحيحاً');

  /// Invalid year validation.
  String get invalidYear => _t('Enter a valid year', 'أدخل سنة صحيحة');

  // ------------------------------------------------------------- Add Goal

  /// Goal form title.
  String get addGoalTitle => _t('Plan an upgrade safely', 'خطّط للترقية بأمان');

  /// Goal title field.
  String get goalNameField => _t('Goal name', 'اسم الهدف');

  /// Goal target field.
  String get targetPriceField =>
      _t('Target price (EGP)', 'السعر المستهدف (ج.م)');

  /// Trade-in asset field.
  String get tradeInField => _t('Trade-in asset', 'أصل الاستبدال');

  /// No trade-in option.
  String get noTradeInOption => _t('No trade-in', 'بدون استبدال');

  /// Monthly essentials field.
  String get essentialsField =>
      _t('Monthly essentials (EGP)', 'المصروفات الأساسية الشهرية (ج.م)');

  /// Monthly income field.
  String get incomeField => _t('Monthly income (EGP)', 'الدخل الشهري (ج.م)');

  /// Monthly operating cost field.
  String get operatingCostField =>
      _t('New monthly running cost (EGP)', 'التكلفة الشهرية الجديدة (ج.م)');

  /// Submit goal CTA.
  String get evaluateGoal => _t('Evaluate & save goal', 'احسب واحفظ الهدف');

  /// Goal saved message.
  String get goalSaved => _t('Upgrade goal saved', 'حفظنا هدف الترقية');

  /// Goal save failed message.
  String get goalSaveFailed => _t(
    'Couldn’t save the goal. Check the numbers and try again.',
    'تعذّر حفظ الهدف. راجع الأرقام وأعد المحاولة.',
  );

  /// Name required validation.
  String get nameRequired => _t('Enter a name', 'أدخل اسماً');
}
