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
}
