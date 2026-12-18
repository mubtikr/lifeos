/// Bilingual copy for the Pulse Life Modules Hub (TASK-506; migrated to the
/// shared ARB layer by T-P6-02).
///
/// Compatibility wrapper: call sites keep using [PulseStrings.of]; the
/// strings themselves live in `lib/l10n/app_en.arb` / `app_ar.arb` and are
/// resolved with `lookupAppLocalizations` so no `AppLocalizations` delegate is
/// required above the widget.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Exact Pulse hub and module-route copy in both supported languages.
class PulseStrings {
  const PulseStrings._(this._l10n, this.isArabic);

  /// Resolves the copy for the active [context] locale.
  factory PulseStrings.of(BuildContext context) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return PulseStrings._(
      lookupAppLocalizations(locale),
      locale.languageCode == 'ar',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active (RTL).
  final bool isArabic;

  /// Hub title.
  String get hubTitle => _l10n.pulseHubTitle;

  /// Hub subtitle.
  String get hubSubtitle => _l10n.pulseHubSubtitle;

  /// Finance module title.
  String get financeTitle => _l10n.pulseFinanceTitle;

  /// Finance module subtitle.
  String get financeSubtitle => _l10n.pulseFinanceSubtitle;

  /// Health & Habits module title.
  String get healthTitle => _l10n.pulseHealthTitle;

  /// Health & Habits module subtitle.
  String get healthSubtitle => _l10n.pulseHealthSubtitle;

  /// Deen & Relations module title.
  String get deenTitle => _l10n.pulseDeenTitle;

  /// Deen & Relations module subtitle.
  String get deenSubtitle => _l10n.pulseDeenSubtitle;

  /// Knowledge Library module title.
  String get knowledgeTitle => _l10n.pulseKnowledgeTitle;

  /// Knowledge Library module subtitle.
  String get knowledgeSubtitle => _l10n.pulseKnowledgeSubtitle;

  /// Desktop War Room entry title.
  String get warRoomTitle => _l10n.pulseWarRoomTitle;

  /// Desktop War Room entry subtitle.
  String get warRoomSubtitle => _l10n.pulseWarRoomSubtitle;

  /// Back affordance tooltip for module routes.
  String get back => _l10n.pulseBack;

  /// Shortcuts wizard route title.
  String get shortcutsTitle => _l10n.pulseShortcutsTitle;

  /// Shortcuts wizard route subtitle.
  String get shortcutsSubtitle => _l10n.pulseShortcutsSubtitle;

  // ------------------------------------------------------ Living statuses

  /// Deen next prayer status ("Asr · 15:42" / "العصر 15:42").
  String nextPrayerStatus(String prayer, String clock) =>
      _l10n.pulseNextPrayerStatus(prayer, clock);

  /// War Room pending proposals status.
  String pendingProposals(int count) => _l10n.pulsePendingProposals(count);

  /// Living-tile status dot semantics prefix.
  String get statusLabel => _l10n.pulseStatusLabel;

  // ------------------------------------------------------------ More rows

  /// "More" section heading.
  String get moreTitle => _l10n.pulseMoreTitle;

  /// Settings utility row.
  String get moreSettings => _l10n.pulseMoreSettings;

  /// Settings row caption.
  String get moreSettingsSubtitle => _l10n.pulseMoreSettingsSubtitle;

  /// AI Memory utility row.
  String get moreMemory => _l10n.pulseMoreMemory;

  /// AI Memory row caption.
  String get moreMemorySubtitle => _l10n.pulseMoreMemorySubtitle;

  /// Devices & Pairing utility row.
  String get moreDevices => _l10n.pulseMoreDevices;

  /// Devices row caption on phones.
  String get moreDevicesScanSubtitle => _l10n.pulseMoreDevicesScanSubtitle;

  /// Devices row caption on desktop.
  String get moreDevicesManageSubtitle => _l10n.pulseMoreDevicesManageSubtitle;

  /// Shortcuts setup utility row caption.
  String get moreShortcutsSubtitle => _l10n.pulseMoreShortcutsSubtitle;

  /// Grace / Rest Mode utility row.
  String get moreGrace => _l10n.pulseMoreGrace;

  /// Grace row caption (status lives in Settings).
  String get moreGraceSubtitle => _l10n.pulseMoreGraceSubtitle;

  /// Help & About utility row.
  String get moreHelp => _l10n.pulseMoreHelp;

  /// Help row caption.
  String get moreHelpSubtitle => _l10n.pulseMoreHelpSubtitle;

  // ------------------------------------------------------------- About

  /// About dialog body.
  String get aboutBody => _l10n.pulseAboutBody;

  /// About dialog legal line.
  String get aboutLegalese => _l10n.pulseAboutLegalese;

  /// Close label.
  String get close => _l10n.pulseClose;
}
