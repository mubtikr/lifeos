/// Feature-local bilingual copy for the Memory Inspector (TASK-406, T-W7-02,
/// T-P6-10 Chapter 7 §3.6 rewrite).
///
/// Kept inside `features/settings/memory_inspector/` — the shared
/// `lib/l10n/*.arb` files belong to other tasks (Doc 01 §8-11).
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/features/settings/memory_inspector/domain/memory_models.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Memory Inspector copy in both supported languages.
class MemoryInspectorStrings {
  const MemoryInspectorStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory MemoryInspectorStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return MemoryInspectorStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Wraps LTR content (queries, file paths, URLs) in Unicode isolates so it
  /// keeps its direction inside an RTL paragraph.
  static String isolateLtr(String value) => '\u2066$value\u2069';

  /// Screen title.
  String get title => _l10n.memoryInspectorCopy1;

  /// Settings row subtitle.
  String get settingsSubtitle => _l10n.memoryInspectorCopy2;

  /// Loading face caption.
  String get loading => _l10n.memoryInspectorCopy3;

  /// Inline refresh progress label.
  String get refreshing => _l10n.memoryInspectorCopy4;

  /// Search field hint.
  String get searchHint => _l10n.memoryInspectorCopy5;

  /// Search field clear button tooltip.
  String get clearSearch => _l10n.memoryInspectorCopy6;

  /// Pinned filter chip.
  String get scopeCurrent => _l10n.memoryInspectorCopy7;

  /// Historical filter chip.
  String get scopeHistorical => _l10n.memoryInspectorCopy8;

  /// "All pillars" filter chip.
  String get pillarAll => _l10n.memoryInspectorCopy9;

  /// Pillar filter label for [key].
  String pillar(String key) => switch (key) {
    'deen' => _l10n.memoryInspectorCopy10,
    'business' => _l10n.memoryInspectorCopy11,
    'career' => _l10n.memoryInspectorCopy12,
    'health' => _l10n.memoryInspectorCopy13,
    'finance' => _l10n.memoryInspectorCopy14,
    'family' => _l10n.memoryInspectorCopy15,
    'growth' => _l10n.memoryInspectorCopy16,
    _ => key,
  };

  /// Empty face title.
  String get emptyTitle => _l10n.memoryInspectorCopy17;

  /// Empty face message.
  String get emptyMessage => _l10n.memoryInspectorCopy18;

  /// Empty face primary CTA.
  String get refresh => _l10n.memoryInspectorCopy19;

  /// No-results title for [query].
  String noResultsTitle(String query) =>
      _l10n.memoryInspectorCopy20(isolateLtr(query));

  /// No-results suggestion line (never a bare "0 results").
  String get noResultsMessage => _l10n.memoryInspectorCopy21;

  /// Offline/Cached indicator copy.
  String get offlineBanner => _l10n.memoryInspectorCopy22;

  /// Error face title.
  String get errorTitle => _l10n.memoryInspectorCopy23;

  /// Error face guidance.
  String get errorMessage => _l10n.memoryInspectorCopy24;

  /// Error face retry CTA.
  String get retry => _l10n.memoryInspectorCopy25;

  /// Generic action failure.
  String get actionFailed => _l10n.memoryInspectorCopy26;

  /// Pin action.
  String get pin => _l10n.memoryInspectorCopy27;

  /// Unpin action.
  String get unpin => _l10n.memoryInspectorCopy28;

  /// Pinned state label.
  String get pinned => _l10n.memoryInspectorCopy29;

  /// Edit action.
  String get edit => _l10n.memoryInspectorCopy30;

  /// Delete action.
  String get delete => _l10n.memoryInspectorCopy31;

  /// Provenance pill label for [modality].
  String modality(SourceModality modality) => switch (modality) {
    SourceModality.chat => _l10n.memoryInspectorCopy32,
    SourceModality.roomMic => _l10n.memoryInspectorCopy33,
    SourceModality.callAudio => _l10n.memoryInspectorCopy34,
    SourceModality.smartGlasses => _l10n.memoryInspectorCopy35,
    SourceModality.mcpTool => _l10n.memoryInspectorCopy36,
    SourceModality.telemetry => _l10n.memoryInspectorCopy37,
    SourceModality.finance => _l10n.memoryInspectorCopy14,
  };

  /// Imported [importance] as a 0–100 label.
  String importance(String importanceDecimal) {
    final percent = importancePercentValue(importanceDecimal);
    return _l10n.memoryInspectorCopy38(percent);
  }

  /// Historical validity line.
  String validity(String from, String? until) {
    final start = MemoryFactView.shortDate(from);
    if (until == null) {
      return _l10n.memoryInspectorCopy39(start);
    }
    return _l10n.memoryInspectorCopy40(
      start,
      MemoryFactView.shortDate(until),
    );
  }

  /// Superseded badge label.
  String get superseded => _l10n.memoryInspectorCopy41;

  /// Successor reference line with a readable successor text.
  String supersededBy(String successor) =>
      _l10n.memoryInspectorCopy42(successor);

  /// Successor line when the newer fact text is unknown (never a raw UUID).
  String get supersededByUnknown => _l10n.memoryInspectorCopy43;

  /// Core token budget meter caption.
  String budget(int used, int limit) => limit > 0
      ? _l10n.memoryInspectorCopy44((used).toString(), (limit).toString())
      : _l10n.memoryInspectorCopy45((used).toString());

  /// Core token budget full caption.
  String get budgetFull => _l10n.memoryInspectorCopy46;

  /// Edit dialog title.
  String get editDialogTitle => _l10n.memoryInspectorCopy47;

  /// Edit dialog fact field label.
  String get editFactLabel => _l10n.memoryInspectorCopy48;

  /// Edit dialog pillar field label.
  String get editPillarLabel => _l10n.memoryInspectorCopy49;

  /// "No pillar" option in the edit dialog.
  String get editNoPillar => _l10n.memoryInspectorCopy50;

  /// Edit dialog importance field label.
  String get editImportanceLabel => _l10n.memoryInspectorCopy51;

  /// Edit dialog save button.
  String get save => _l10n.memoryInspectorCopy52;

  /// Dialog cancel button.
  String get cancel => _l10n.memoryInspectorCopy53;

  /// Dialog close button.
  String get close => _l10n.memoryInspectorCopy54;

  /// Edit dialog invalid importance message.
  String get editInvalid => _l10n.memoryInspectorCopy55;

  /// Edit dialog empty fact text message.
  String get editEmptyText => _l10n.memoryInspectorCopy56;

  /// Delete confirm dialog title.
  String get deleteDialogTitle => _l10n.memoryInspectorCopy57;

  /// Delete confirm dialog body.
  String get deleteDialogBody => _l10n.memoryInspectorCopy58;

  /// Delete confirm button.
  String get deleteConfirm => _l10n.memoryInspectorCopy59;

  /// Pin budget error copy (calm, no raw HTTP codes — Doc 01 §8-9.5).
  String get coreBudgetError => _l10n.memoryInspectorCopy60;

  /// Generic pin failure copy.
  String get pinFailed => _l10n.memoryInspectorCopy61;

  /// Generic delete failure copy.
  String get deleteFailed => _l10n.memoryInspectorCopy62;

  /// Generic edit failure copy.
  String get editFailed => _l10n.memoryInspectorCopy63;

  /// Delete success snackbar.
  String get deletedSnack => _l10n.memoryInspectorCopy64;

  /// Undo action label.
  String get undo => _l10n.memoryInspectorCopy65;

  /// Restore success snackbar.
  String get restoredSnack => _l10n.memoryInspectorCopy66;

  /// Restore failure snackbar.
  String get restoreFailed => _l10n.memoryInspectorCopy67;

  /// Pin/unpin success snackbar.
  String get pinSaved => _l10n.memoryInspectorCopy68;

  /// Edit success snackbar.
  String get editSaved => _l10n.memoryInspectorCopy69;

  /// Detail pane title.
  String get detailTitle => _l10n.memoryInspectorCopy70;

  /// Detail pane empty placeholder.
  String get detailEmpty => _l10n.memoryInspectorCopy71;

  /// Source section label.
  String get sourceLabel => _l10n.memoryInspectorCopy72;

  /// Source excerpt label.
  String get sourceExcerptLabel => _l10n.memoryInspectorCopy73;

  /// Source title label.
  String get sourceTitleLabel => _l10n.memoryInspectorCopy74;

  /// Source device label.
  String get deviceLabel => _l10n.memoryInspectorCopy75;

  /// Participants label.
  String get participantsLabel => _l10n.memoryInspectorCopy76;

  /// History section title.
  String get historyTitle => _l10n.memoryInspectorCopy77;

  /// History empty line.
  String get historyEmpty => _l10n.memoryInspectorCopy78;

  /// History unavailable line.
  String get historyUnavailable => _l10n.memoryInspectorCopy79;

  /// History relation label.
  String relation(String? relation) => switch (relation) {
    'supersedes' => _l10n.memoryInspectorCopy80,
    'superseded_by' => _l10n.memoryInspectorCopy81,
    'current' => _l10n.memoryInspectorCopy82,
    'historical' => _l10n.memoryInspectorCopy83,
    _ => _l10n.memoryInspectorCopy84,
  };

  /// History chain fallback label when a node has no text.
  String get historyUnknownFact => _l10n.memoryInspectorCopy85;

  /// Pagination footer count.
  String showingCount(int shown, int total) =>
      _l10n.memoryInspectorCopy86((shown).toString(), (total).toString());

  /// Load more button.
  String get loadMore => _l10n.memoryInspectorCopy87;

  /// Load more progress.
  String get loadingMore => _l10n.memoryInspectorCopy88;

  /// Load more failure.
  String get loadMoreFailed => _l10n.memoryInspectorCopy89;

  /// Bulk selection toggle.
  String get selectFacts => _l10n.memoryInspectorCopy90;

  /// Bulk mode done toggle.
  String get selectDone => _l10n.memoryInspectorCopy91;

  /// Bulk selection count.
  String selectedCount(int count) =>
      _l10n.memoryInspectorCopy92((count).toString());

  /// Bulk pin action.
  String get bulkPin => _l10n.memoryInspectorCopy93;

  /// Bulk unpin action.
  String get bulkUnpin => _l10n.memoryInspectorCopy94;

  /// Bulk delete action.
  String get bulkDelete => _l10n.memoryInspectorCopy95;

  /// Bulk delete confirm title.
  String get bulkDeleteTitle => _l10n.memoryInspectorCopy96;

  /// Bulk delete confirm body.
  String bulkDeleteBody(int count) =>
      _l10n.memoryInspectorCopy97((count).toString());

  /// Bulk action success snackbar.
  String bulkDone(int count) => _l10n.memoryInspectorCopy98((count).toString());

  /// Bulk action failure snackbar.
  String get bulkFailed => _l10n.memoryInspectorCopy99;

  /// Text field clear tooltip.
  String get clear => _l10n.memoryInspectorCopy100;

  /// Localized message for a server error code (falls back to [detail]).
  String serverMessage({String? code, String? detail}) {
    final localized = switch (code) {
      'memory_core_budget' => coreBudgetError,
      'validation_error' => _l10n.memoryInspectorCopy101,
      'fact_not_found' || 'not_found' => _l10n.memoryInspectorCopy102,
      'fact_text_too_long' || 'text_too_long' => _l10n.memoryInspectorCopy103,
      'importance_out_of_range' || 'invalid_importance' => editInvalid,
      'memory_not_found' => _l10n.memoryInspectorCopy102,
      _ => null,
    };
    if (localized != null) return localized;
    final trimmed = detail?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return actionFailed;
  }
}
