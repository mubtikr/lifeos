/// Feature-local bilingual copy for the Memory Inspector (TASK-406, T-W7-02,
/// T-P6-10 Chapter 7 §3.6 rewrite).
///
/// Kept inside `features/settings/memory_inspector/` — the shared
/// `lib/l10n/*.arb` files belong to other tasks (Doc 01 §8-11).
library;

import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Memory Inspector copy in both supported languages.
class MemoryInspectorStrings {
  const MemoryInspectorStrings._(this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory MemoryInspectorStrings.of(BuildContext context) =>
      MemoryInspectorStrings._(
        Localizations.localeOf(context).languageCode == 'ar',
      );

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Wraps LTR content (queries, file paths, URLs) in Unicode isolates so it
  /// keeps its direction inside an RTL paragraph.
  static String isolateLtr(String value) => '\u2066$value\u2069';

  String _t(String en, String ar) => isArabic ? ar : en;

  /// Screen title.
  String get title => _t('Memory', 'الذاكرة');

  /// Settings row subtitle.
  String get settingsSubtitle => _t(
    'Review, pin, edit or forget what Laya remembers',
    'راجع ما تتذكّره لايا، وثبّته أو عدّله أو احذفه.',
  );

  /// Loading face caption.
  String get loading => _t('Loading your memory…', 'جارٍ تحميل ذاكرتك…');

  /// Inline refresh progress label.
  String get refreshing => _t('Refreshing…', 'جارٍ التحديث…');

  /// Search field hint.
  String get searchHint => _t('Search your memory', 'ابحث في ذاكرتك');

  /// Search field clear button tooltip.
  String get clearSearch => _t('Clear search', 'امسح البحث');

  /// Pinned filter chip.
  String get scopeCurrent => _t('Current', 'الحالية');

  /// Historical filter chip.
  String get scopeHistorical => _t('Historical', 'التاريخية');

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
    'growth' => _t('Growth', 'النمو'),
    _ => key,
  };

  /// Empty face title.
  String get emptyTitle => _t('No memories yet.', 'لا ذكريات بعد.');

  /// Empty face message.
  String get emptyMessage => _t(
    "Laya remembers facts as you use LifeOS — they'll appear here.",
    'تتذكّر لايا الحقائق أثناء استخدامك LifeOS، وستظهر هنا.',
  );

  /// Empty face primary CTA.
  String get refresh => _t('Refresh', 'حدّث الصفحة');

  /// No-results title for [query].
  String noResultsTitle(String query) => _t(
    'No results for "${isolateLtr(query)}".',
    'لا نتائج لـ «${isolateLtr(query)}».',
  );

  /// No-results suggestion line (never a bare "0 results").
  String get noResultsMessage => _t(
    'Try a different pillar or a shorter word.',
    'جرّب تغيير المحور أو استخدم كلمة أقصر.',
  );

  /// Offline/Cached indicator copy.
  String get offlineBanner => _t(
    "You're offline — showing your cached memory. It syncs when you reconnect.",
    'أنت غير متصل — نعرض ذاكرتك المحفوظة، وستتزامن عند عودة الاتصال.',
  );

  /// Error face title.
  String get errorTitle => _t(
    "We couldn't load your memory.",
    'تعذّر تحميل ذاكرتك.',
  );

  /// Error face guidance.
  String get errorMessage => _t(
    'Check your connection and try again.',
    'تحقّق من اتصالك وحاول مرة أخرى.',
  );

  /// Error face retry CTA.
  String get retry => _t('Retry', 'أعد المحاولة');

  /// Generic action failure.
  String get actionFailed => _t(
    "We couldn't finish that action.",
    'تعذّر إكمال الإجراء.',
  );

  /// Pin action.
  String get pin => _t('Pin', 'ثبّت');

  /// Unpin action.
  String get unpin => _t('Unpin', 'أزل التثبيت');

  /// Pinned state label.
  String get pinned => _t('Pinned', 'مثبّتة');

  /// Edit action.
  String get edit => _t('Edit', 'عدّل');

  /// Delete action.
  String get delete => _t('Delete', 'احذف');

  /// Provenance pill label for [modality].
  String modality(SourceModality modality) => switch (modality) {
    SourceModality.chat => _t('Chat', 'محادثة'),
    SourceModality.roomMic => _t('Room Mic', 'ميكروفون الغرفة'),
    SourceModality.callAudio => _t('Call', 'مكالمة'),
    SourceModality.smartGlasses => _t('Smart Glasses', 'نظارة ذكية'),
    SourceModality.mcpTool => _t('MCP Tool', 'أداة MCP'),
    SourceModality.telemetry => _t('Usage Data', 'بيانات الاستخدام'),
    SourceModality.finance => _t('Finance', 'المالية'),
  };

  /// Imported [importance] as a 0–100 label.
  String importance(String importanceDecimal) {
    final percent = importancePercentValue(importanceDecimal);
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
      'صالحة من $start إلى ${MemoryFactView.shortDate(until)}',
    );
  }

  /// Superseded badge label.
  String get superseded => _t('Superseded', 'مستبدلة');

  /// Successor reference line with a readable successor text.
  String supersededBy(String successor) => _t(
    'Replaced by: $successor',
    'مستبدلة بحقيقة أحدث: $successor',
  );

  /// Successor line when the newer fact text is unknown (never a raw UUID).
  String get supersededByUnknown => _t(
    'Replaced by a newer fact',
    'مستبدلة بحقيقة أحدث',
  );

  /// Core token budget meter caption.
  String budget(int used, int limit) => limit > 0
      ? _t(
          'Core memory $used / $limit tokens',
          'الذاكرة الأساسية $used / $limit رمز',
        )
      : _t('Core memory $used tokens', 'الذاكرة الأساسية $used رمز');

  /// Core token budget full caption.
  String get budgetFull => _t(
    'Core memory is full',
    'الذاكرة الأساسية ممتلئة',
  );

  /// Edit dialog title.
  String get editDialogTitle => _t('Edit memory', 'عدّل الذاكرة');

  /// Edit dialog fact field label.
  String get editFactLabel => _t('Fact', 'الحقيقة');

  /// Edit dialog pillar field label.
  String get editPillarLabel => _t('Pillar', 'المحور');

  /// "No pillar" option in the edit dialog.
  String get editNoPillar => _t('No pillar', 'بلا محور');

  /// Edit dialog importance field label.
  String get editImportanceLabel =>
      _t('Importance (0–100%)', 'درجة الأهمية (0–100٪)');

  /// Edit dialog save button.
  String get save => _t('Save', 'احفظ');

  /// Dialog cancel button.
  String get cancel => _t('Cancel', 'إلغاء');

  /// Dialog close button.
  String get close => _t('Close', 'إغلاق');

  /// Edit dialog invalid importance message.
  String get editInvalid => _t(
    'Enter an importance between 0 and 100%.',
    'أدخل درجة أهمية بين ٠ و١٠٠٪.',
  );

  /// Edit dialog empty fact text message.
  String get editEmptyText => _t(
    'Write the fact first.',
    'اكتب الحقيقة أولاً.',
  );

  /// Delete confirm dialog title.
  String get deleteDialogTitle => _t(
    'Forget this memory?',
    'هل تريد نسيان هذه الذاكرة؟',
  );

  /// Delete confirm dialog body.
  String get deleteDialogBody => _t(
    "We'll delete this fact permanently. This can't be undone.",
    'سنحذف هذه الحقيقة نهائيًا، ولا يمكن التراجع.',
  );

  /// Delete confirm button.
  String get deleteConfirm => _t('Forget memory', 'انسَ الذاكرة');

  /// Pin budget error copy (calm, no raw HTTP codes — Doc 01 §8-9.5).
  String get coreBudgetError => _t(
    'Your pinned core memory is full (800 tokens). Unpin a fact first.',
    'ذاكرتك الأساسية المثبّتة ممتلئة (800 رمز). أزل تثبيت حقيقة أولاً.',
  );

  /// Generic pin failure copy.
  String get pinFailed => _t(
    "We couldn't update the pin. Try again.",
    'تعذّر تحديث التثبيت. حاول مرة أخرى.',
  );

  /// Generic delete failure copy.
  String get deleteFailed => _t(
    "We couldn't delete the memory. Try again.",
    'تعذّر حذف الذاكرة. حاول مرة أخرى.',
  );

  /// Generic edit failure copy.
  String get editFailed => _t(
    "We couldn't save the edit. Try again.",
    'تعذّر حفظ التعديل. حاول مرة أخرى.',
  );

  /// Delete success snackbar.
  String get deletedSnack => _t('Memory forgotten', 'تم نسيان الذاكرة');

  /// Undo action label.
  String get undo => _t('Undo', 'تراجع');

  /// Restore success snackbar.
  String get restoredSnack => _t('Memory restored', 'تمت استعادة الذاكرة');

  /// Restore failure snackbar.
  String get restoreFailed => _t(
    "We couldn't restore the memory.",
    'تعذّر استعادة الذاكرة.',
  );

  /// Pin/unpin success snackbar.
  String get pinSaved => _t('Pin updated', 'تم تحديث التثبيت');

  /// Edit success snackbar.
  String get editSaved => _t('Changes saved', 'تم حفظ التعديل');

  /// Detail pane title.
  String get detailTitle => _t('Fact details', 'تفاصيل الحقيقة');

  /// Detail pane empty placeholder.
  String get detailEmpty => _t(
    'Select a fact to see its source, history and actions.',
    'اختر حقيقة لعرض مصدرها وسجلها وإجراءاتها.',
  );

  /// Source section label.
  String get sourceLabel => _t('Source', 'المصدر');

  /// Source excerpt label.
  String get sourceExcerptLabel => _t('Excerpt', 'مقتطف');

  /// Source title label.
  String get sourceTitleLabel => _t('From', 'من');

  /// Source device label.
  String get deviceLabel => _t('Captured on', 'سُجّلت على');

  /// Participants label.
  String get participantsLabel => _t('With', 'مع');

  /// History section title.
  String get historyTitle => _t('History', 'السجل');

  /// History empty line.
  String get historyEmpty => _t(
    'No earlier version of this fact.',
    'لا توجد نسخة أقدم من هذه الحقيقة.',
  );

  /// History unavailable line.
  String get historyUnavailable => _t(
    "History isn't available right now.",
    'السجل غير متاح حاليًا.',
  );

  /// History relation label.
  String relation(String? relation) => switch (relation) {
    'supersedes' => _t('Supersedes', 'تستبدل'),
    'superseded_by' => _t('Superseded by', 'استُبدلت بـ'),
    'current' => _t('Current', 'حالية'),
    'historical' => _t('Historical', 'تاريخية'),
    _ => _t('Version', 'نسخة'),
  };

  /// History chain fallback label when a node has no text.
  String get historyUnknownFact => _t('A newer fact', 'حقيقة أحدث');

  /// Pagination footer count.
  String showingCount(int shown, int total) =>
      _t('Showing $shown of $total', 'عرض $shown من $total');

  /// Load more button.
  String get loadMore => _t('Load more', 'حمّل المزيد');

  /// Load more progress.
  String get loadingMore => _t('Loading more…', 'جارٍ تحميل المزيد…');

  /// Load more failure.
  String get loadMoreFailed => _t(
    "We couldn't load more facts. Try again.",
    'تعذّر تحميل المزيد من الحقائق. حاول مرة أخرى.',
  );

  /// Bulk selection toggle.
  String get selectFacts => _t('Select', 'تحديد');

  /// Bulk mode done toggle.
  String get selectDone => _t('Done', 'تم');

  /// Bulk selection count.
  String selectedCount(int count) => _t('$count selected', 'تم تحديد $count');

  /// Bulk pin action.
  String get bulkPin => _t('Pin selected', 'ثبّت المحدد');

  /// Bulk unpin action.
  String get bulkUnpin => _t('Unpin selected', 'أزل تثبيت المحدد');

  /// Bulk delete action.
  String get bulkDelete => _t('Delete selected', 'احذف المحدد');

  /// Bulk delete confirm title.
  String get bulkDeleteTitle => _t(
    'Forget selected memories?',
    'هل تريد نسيان الذكريات المحددة؟',
  );

  /// Bulk delete confirm body.
  String bulkDeleteBody(int count) => _t(
    "We'll delete $count facts permanently. This can't be undone.",
    'سنحذف $count حقائق نهائيًا، ولا يمكن التراجع.',
  );

  /// Bulk action success snackbar.
  String bulkDone(int count) =>
      _t('$count facts updated', 'تم تحديث $count حقائق');

  /// Bulk action failure snackbar.
  String get bulkFailed => _t(
    "We couldn't finish the bulk action.",
    'تعذّر إكمال الإجراء الجماعي.',
  );

  /// Text field clear tooltip.
  String get clear => _t('Clear', 'امسح');

  /// Localized message for a server error code (falls back to [detail]).
  String serverMessage({String? code, String? detail}) {
    final localized = switch (code) {
      'memory_core_budget' => coreBudgetError,
      'validation_error' => _t(
        'Check the highlighted fields and try again.',
        'تحقّق من الحقول وحاول مرة أخرى.',
      ),
      'fact_not_found' || 'not_found' => _t(
        'This fact no longer exists.',
        'لم تعد هذه الحقيقة موجودة.',
      ),
      'fact_text_too_long' || 'text_too_long' => _t(
        'The fact text is too long.',
        'نص الحقيقة طويل جدًا.',
      ),
      'importance_out_of_range' || 'invalid_importance' => editInvalid,
      'memory_not_found' => _t(
        'This fact no longer exists.',
        'لم تعد هذه الحقيقة موجودة.',
      ),
      _ => null,
    };
    if (localized != null) return localized;
    final trimmed = detail?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return actionFailed;
  }
}
