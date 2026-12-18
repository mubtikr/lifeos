/// Shared localization helpers for the LifeOS en/ar app layer.
///
/// Import this barrel for locale normalization, `AppLocalizations` lookup
/// outside the widget tree, bidi isolates, locale-aware formatters and
/// structured server-problem localization.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'l10n_bidi.dart';
export 'l10n_formatters.dart';
export 'l10n_locale.dart';
export 'l10n_problem.dart';

/// Resolves generated copy for the active locale without requiring an
/// `AppLocalizations` delegate above [context].
AppLocalizations l10nFor(BuildContext context) =>
    lookupAppLocalizations(normalizedLocale(Localizations.localeOf(context)));
