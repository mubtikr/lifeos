/// Feature-local bilingual copy for the Future Self Coach (TASK-404).
///
/// Kept inside `features/future_self/` so the TASK-404 Allowed PR Scope stays
/// exact — the shared `lib/l10n/*.arb` files belong to other tasks (same
/// convention as `memory_inspector_strings.dart`, Doc 01 §8-11).
library;

import 'package:material_ui/material_ui.dart';

/// Exact Future Self Coach copy in both supported languages.
class FutureSelfStrings {
  const FutureSelfStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory FutureSelfStrings.of(BuildContext context) => FutureSelfStrings._(
    Localizations.localeOf(context).languageCode == 'ar',
  );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// North Star card title.
  String get northStarTitle => _t('North Star', 'النجم المرشد');

  /// Vision section label.
  String get visionLabel => _t('Vision', 'الرؤية');

  /// Anti-Vision section label.
  String get antiVisionLabel => _t('Anti-Vision', 'الرؤية المضادة');

  /// Shown when no vision statement exists yet.
  String get noVision => _t(
    'No vision statement yet.',
    'لا يوجد بيان رؤية بعد.',
  );

  /// Shown when no anti-vision narrative exists yet.
  String get noAntiVision => _t(
    'No anti-vision written yet.',
    'لم تُكتب الرؤية المضادة بعد.',
  );

  /// Goal Tree card title.
  String get goalTreeTitle => _t('Goal Tree', 'شجرة الأهداف');

  /// Shown when the Goal Tree has no goals.
  String get noGoals => _t(
    'No goals yet — add Boss Fights in onboarding.',
    'لا توجد أهداف بعد — أضف معاركك الكبرى في الإعداد.',
  );

  /// Coach chat section title.
  String get coachTitle => _t('Coach', 'المرشد');

  /// Coach chat empty hint.
  String get coachEmptyHint => _t(
    'Ask your Future Self coach about your week.',
    'اسأل مرشد ذاتك المستقبلية عن أسبوعك.',
  );

  /// Chat input hint.
  String get coachInputHint => _t('Message your coach', 'راسل مرشدك');

  /// Send button tooltip/label.
  String get send => _t('Send', 'إرسال');

  /// Loading face caption.
  String get loading =>
      _t('Loading your Future Self…', 'جارٍ تحميل ذاتك المستقبلية…');

  /// Empty face title (Doc 01 §8-3.2: guidance + one clear CTA).
  String get emptyTitle => _t(
    'Your Future Self starts with one sentence.',
    'يبدأ ذاتك المستقبلية بجملة واحدة.',
  );

  /// Empty face message.
  String get emptyMessage => _t(
    'Complete your North Star vision in onboarding, or refresh to pull your '
        'goals.',
    'أكمل رؤيتك في الإعداد، أو حدّث لجلب أهدافك.',
  );

  /// Empty face CTA / generic retry label.
  String get refresh => _t('Refresh', 'تحديث');

  /// Offline banner copy.
  String get offlineBanner => _t(
    'Showing saved data — reconnecting…',
    'عرض البيانات المحفوظة — إعادة الاتصال…',
  );

  /// Error face title.
  String get errorTitle => _t(
    "Couldn't load your Future Self",
    'تعذّر تحميل ذاتك المستقبلية',
  );

  /// Calm error copy (never raw codes or stack traces).
  String get errorMessage => _t(
    "The coach couldn't respond. Check your connection and try again.",
    'لم يتمكن المرشد من الرد. تحقق من اتصالك وحاول مرة أخرى.',
  );

  /// Retry action label.
  String get retry => _t('Retry', 'إعادة المحاولة');

  /// Acquisition ROI card title.
  String get acquisitionRoiTitle => _t('Acquisition ROI', 'عائد الاستحواذ');

  /// Free option row label.
  String get freeOption => _t('Free', 'مجاني');

  /// Paid option row label.
  String get paidOption => _t('Best value', 'الأفضل قيمة');

  /// Budget check row label.
  String get budgetCheck => _t('Budget check', 'فحص الميزانية');

  /// Weekly Scorecard card title.
  String get weeklyScorecardTitle => _t(
    'Weekly Life Review',
    'مراجعة الحياة الأسبوعية',
  );

  /// Memory Strip line inside the Weekly Scorecard.
  String memoryStripDays(int days) =>
      _t('Memory Strip · $days days', 'شريط الذاكرة · $days أيام');

  /// Supervisor proposal card title fallback.
  String get supervisorProposalTitle => _t(
    'Supervisor Proposal',
    'اقتراح المشرف',
  );

  /// Supervisor proposal approval note.
  String get supervisorPhaseNote => _t(
    'Changes only apply after your approval.',
    'لا تُطبَّق التغييرات إلا بعد موافقتك.',
  );

  /// MCP approval card title.
  String get mcpApprovalTitle => _t('MCP tool approval', 'موافقة أداة MCP');

  /// MCP approval server row label.
  String get mcpServer => _t('Server', 'الخادم');

  /// MCP approval tool row label.
  String get mcpTool => _t('Tool', 'الأداة');

  /// MCP approval arguments row label.
  String get mcpArguments => _t('Arguments', 'الوسائط');

  /// MCP approval note.
  String get mcpApprovalNote => _t(
    'Approval-gated write — nothing runs until you approve.',
    'كتابة تتطلب موافقة — لا شيء يُنفَّذ قبل موافقتك.',
  );

  /// Unknown future card fallback label.
  String unknownCard(String kind) => _t(
    'Card: $kind',
    'بطاقة: $kind',
  );

  /// Pillar display label for [key].
  String pillar(String key) => switch (key) {
    'deen' => _t('Deen', 'الدين'),
    'business' => _t('Business', 'الأعمال'),
    'career' => _t('Career', 'المسار المهني'),
    'health' => _t('Health', 'الصحة'),
    'finance' => _t('Finance', 'المالية'),
    'family' => _t('Family', 'العائلة'),
    'growth' => _t('Knowledge', 'المعرفة'),
    _ => key,
  };
}
