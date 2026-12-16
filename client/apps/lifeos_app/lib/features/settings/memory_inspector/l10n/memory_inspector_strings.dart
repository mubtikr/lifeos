/// Feature-local bilingual copy for the AI Memory Inspector (TASK-406).
///
/// Kept inside `features/settings/memory_inspector/` so the TASK-406 Allowed
/// PR Scope stays exact — the shared `lib/l10n/*.arb` files belong to other
/// tasks (same convention as `knowledge_strings.dart`, Doc 01 §8-11).
library;

import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:material_ui/material_ui.dart';

/// Exact AI Memory Inspector copy in both supported languages.
class MemoryInspectorStrings {
  const MemoryInspectorStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory MemoryInspectorStrings.of(BuildContext context) =>
      MemoryInspectorStrings._(
        Localizations.localeOf(context).languageCode == 'ar',
      );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Screen title.
  String get title => _t('AI Memory Inspector', 'مفتش ذاكرة الذكاء الاصطناعي');

  /// Settings row subtitle.
  String get settingsSubtitle => _t(
    'Review, pin, edit or forget what Laya remembers',
    'راجع وثبّت وعدّل أو انسَ ما يتذكّره لايا',
  );

  /// Loading face caption.
  String get loading => _t('Loading your memory…', 'جارٍ تحميل ذاكرتك…');

  /// Search field hint.
  String get searchHint => _t('Search your memory', 'ابحث في ذاكرتك');

  /// Pinned filter chip.
  String get scopeCurrent => _t('Current Truth', 'الحقيقة الحالية');

  /// Historical filter chip.
  String get scopeHistorical => _t('Historical', 'السجل التاريخي');

  /// "All pillars" filter chip.
  String get pillarAll => _t('All', 'الكل');

  /// Pillar filter label for [key].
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

  /// Empty face title.
  String get emptyTitle => _t('Your memory is empty.', 'ذاكرتك فارغة.');

  /// Empty face message.
  String get emptyMessage => _t(
    "Laya remembers facts as you use LifeOS — they'll appear here.",
    'يتذكّر لايا الحقائق أثناء استخدامك للحياة — وستظهر هنا.',
  );

  /// Empty face primary CTA.
  String get refresh => _t('Refresh', 'تحديث');

  /// No-results title for [query].
  String noResultsTitle(String query) =>
      _t('No memories match "$query".', 'لا توجد ذكريات مطابقة لـ"$query".');

  /// No-results suggestion line (ui-ux-pro-max: never a bare "0 results").
  String get noResultsMessage => _t(
    'Try a pillar filter or a shorter word.',
    'جرّب مرشّح محور أو كلمة أقصر.',
  );

  /// Offline/Cached indicator copy.
  String get offlineBanner => _t(
    "You're offline — showing your cached memory. It syncs when you reconnect.",
    'أنت غير متصل — نعرض ذاكرتك المحفوظة، وستتزامن عند عودة الاتصال.',
  );

  /// Error face title.
  String get errorTitle => _t(
    'Something went wrong loading your memory.',
    'حدث خطأ أثناء تحميل ذاكرتك.',
  );

  /// Error face guidance.
  String get errorMessage => _t(
    'Check your connection and try again.',
    'تحقّق من اتصالك وحاول مرة أخرى.',
  );

  /// Error face retry CTA.
  String get retry => _t('Retry', 'إعادة المحاولة');

  /// Pin action.
  String get pin => _t('Pin', 'ثبّت');

  /// Unpin action.
  String get unpin => _t('Unpin', 'أزل التثبيت');

  /// Pinned state label.
  String get pinned => _t('Pinned', 'مثبّتة');

  /// Edit action.
  String get edit => _t('Edit', 'تعديل');

  /// Delete action.
  String get delete => _t('Delete', 'حذف');

  /// Provenance pill label for [modality].
  String modality(SourceModality modality) => switch (modality) {
    SourceModality.chat => _t('Chat', 'محادثة'),
    SourceModality.roomMic => _t('Room Mic', 'ميكروفون الغرفة'),
    SourceModality.callAudio => _t('Meeting', 'اجتماع'),
    SourceModality.smartGlasses => _t('Smart Glasses', 'نظارة ذكية'),
    SourceModality.mcpTool => _t('Chess MCP', 'شطرنج MCP'),
    SourceModality.telemetry => _t('Telemetry', 'قياسات'),
    SourceModality.finance => _t('Finance', 'مالية'),
  };

  /// Imported [importance] as a 0–100 label.
  String importance(String importanceDecimal) {
    final value = double.tryParse(importanceDecimal) ?? 0.5;
    final percent = (value * 100).round().clamp(0, 100);
    return _t('Importance $percent%', 'الأهمية $percent٪');
  }

  /// Historical validity line.
  String validity(String from, String? until) {
    final start = MemoryFactView.shortDate(from);
    if (until == null) {
      return _t('Since $start', 'منذ $start');
    }
    return _t(
      'Valid $start → ${MemoryFactView.shortDate(until)}',
      'صالحة $start ← ${MemoryFactView.shortDate(until)}',
    );
  }

  /// Superseded badge label.
  String get superseded => _t('Superseded', 'مستبدلة');

  /// Successor reference line.
  String supersededBy(String successor) =>
      _t('Replaced by $successor', 'استُبدلت بـ $successor');

  /// Edit dialog title.
  String get editDialogTitle => _t('Edit memory', 'تعديل الذاكرة');

  /// Edit dialog fact field label.
  String get editFactLabel => _t('Fact', 'الحقيقة');

  /// Edit dialog pillar field label.
  String get editPillarLabel => _t('Pillar', 'المحور');

  /// Edit dialog importance field label.
  String get editImportanceLabel => _t('Importance (0–1)', 'الأهمية (٠–١)');

  /// Edit dialog save button.
  String get save => _t('Save', 'حفظ');

  /// Dialog cancel button.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Edit dialog invalid importance message.
  String get editInvalid => _t(
    'Importance must be between 0 and 1.',
    'يجب أن تكون الأهمية بين ٠ و١.',
  );

  /// Delete confirm dialog title.
  String get deleteDialogTitle =>
      _t('Forget this memory?', 'نسيان هذه الذاكرة؟');

  /// Delete confirm dialog body.
  String get deleteDialogBody => _t(
    'This removes the fact from your memory permanently.',
    'سيؤدي هذا إلى إزالة الحقيقة من ذاكرتك نهائيًا.',
  );

  /// Delete confirm button.
  String get deleteConfirm => _t('Delete', 'حذف');

  /// Pin budget error copy (calm, no raw HTTP codes — Doc 01 §8-9.5).
  String get coreBudgetError => _t(
    'Your pinned core block is full (800 tokens). Unpin something first.',
    'كتلتك الأساسية المثبّتة ممتلئة (٨٠٠ رمز). أزِل تثبيت أولاً.',
  );

  /// Generic pin failure copy.
  String get pinFailed => _t(
    'Could not update the pin. Try again.',
    'تعذّر تحديث التثبيت. حاول مرة أخرى.',
  );

  /// Generic delete failure copy.
  String get deleteFailed => _t(
    'Could not delete the memory. Try again.',
    'تعذّر حذف الذاكرة. حاول مرة أخرى.',
  );

  /// Generic edit failure copy.
  String get editFailed => _t(
    'Could not save the edit. Try again.',
    'تعذّر حفظ التعديل. حاول مرة أخرى.',
  );
}
