/// Bilingual copy for the Menu Bar Popover (migrated to the shared ARB layer
/// by T-P6-02).
///
/// Compatibility wrapper: call sites keep using [MenubarStrings.of]; the
/// strings themselves live in `lib/l10n/app_en.arb` / `app_ar.arb` with ICU
/// plurals for elapsed minutes, focus minutes and pending sessions.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact popover copy in both supported languages.
class MenubarStrings {
  const MenubarStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory MenubarStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return MenubarStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Popover heading.
  String get title => _l10n.menubarTitle;

  /// Empty state title (no Highlight locked today).
  String get emptyTitle => _l10n.menubarEmptyTitle;

  /// Empty state guidance.
  String get emptyMessage => _l10n.menubarEmptyMessage;

  /// Empty state CTA.
  String get emptyCta => _l10n.menubarEmptyCta;

  /// Label above the Highlight title.
  String get highlightLabel => _l10n.menubarHighlightLabel;

  /// Laser running label (live elapsed minutes appended by the widget).
  String laserActive(int minutes) => _l10n.menubarLaserActive(minutes);

  /// Laser idle label.
  String get laserIdle => _l10n.menubarLaserIdle;

  /// Primary CTA while idle.
  String get startLaser => _l10n.menubarStartLaser;

  /// Primary CTA while active.
  String get pauseLaser => _l10n.menubarPauseLaser;

  /// Breakdown heading.
  String get breakdownTitle => _l10n.menubarBreakdownTitle;

  /// Deep Work bucket.
  String get deepWork => _l10n.menubarDeepWork;

  /// Work Maintenance bucket.
  String get workMaintenance => _l10n.menubarWorkMaintenance;

  /// Drift bucket.
  String get drift => _l10n.menubarDrift;

  /// Minutes formatting for a bucket.
  String minutes(int value) => _l10n.menubarMinutes(value);

  /// Quick-capture heading.
  String get quickCaptureTitle => _l10n.menubarQuickCaptureTitle;

  /// Global hotkey hint (physical shortcut token, never translated).
  String get hotkeyHint => '⌘⇧Space';

  /// Screen-reader label for the global hotkey hint glyphs.
  String get hotkeyHintSemantics => _l10n.menubarHotkeyHintSemantics;

  /// Expense capture row.
  String get captureExpense => _l10n.menubarCaptureExpense;

  /// Task capture row.
  String get captureTask => _l10n.menubarCaptureTask;

  /// Idea capture row.
  String get captureIdea => _l10n.menubarCaptureIdea;

  /// Book quote capture row.
  String get captureBookQuote => _l10n.menubarCaptureBookQuote;

  /// Reason shown on rows whose module has not shipped yet.
  String get comingSoon => _l10n.menubarComingSoon;

  /// Distraction blocker heading.
  String get blockerTitle => _l10n.menubarBlockerTitle;

  /// Reason shown while macOS shielding is not built yet.
  String get blockerReason => _l10n.menubarBlockerReason;

  /// Offline banner copy with the pending buffer count.
  String offlinePending(int pending) => _l10n.menubarOfflinePending(pending);

  /// Offline explanatory line.
  String get offlineBody => _l10n.menubarOfflineBody;

  /// Error title.
  String get errorTitle => _l10n.menubarErrorTitle;

  /// Error message.
  String get errorMessage => _l10n.menubarErrorMessage;

  /// Retry action label.
  String get retry => _l10n.menubarRetry;

  /// Periodic refresh note.
  String get refreshingNote => _l10n.menubarRefreshingNote;
}
