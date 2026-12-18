/// Feature-local bilingual copy for the Memory Filmstrip (T-W5-02, T-P6-08
/// Chapter 5 §6.3 fixes). Kept inside the feature so shared ARB ownership
/// stays with the localization pipeline task.
library;

import 'package:lifeos_app/core/l10n/l10n_locale.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Memory Filmstrip copy in English and Arabic, aware of the active range.
class FilmstripStrings {
  const FilmstripStrings._(
    this._l10n, {
    required this.isArabic,
    required this.isMonth,
  });

  /// Resolves copy for the active locale and [range] (`week` or `month`).
  factory FilmstripStrings.of(BuildContext context, {String range = 'week'}) {
    final locale = normalizedLocale(Localizations.localeOf(context));
    return FilmstripStrings._(
      lookupAppLocalizations(locale),
      isArabic: locale.languageCode == 'ar',
      isMonth: range == 'month',
    );
  }

  final AppLocalizations _l10n;

  /// Whether Arabic copy is active.
  final bool isArabic;

  /// Whether the month range is selected.
  final bool isMonth;

  /// Strip title for the active range.
  String get title => isMonth ? _l10n.filmstripCopy1 : _l10n.filmstripCopy2;

  /// Week range toggle label.
  String get weekLabel => _l10n.filmstripCopy3;

  /// Month range toggle label.
  String get monthLabel => _l10n.filmstripCopy4;

  /// Empty strip guidance (Arabic rewrite: no negative opening, clear CTA).
  String get emptyMessage =>
      isMonth ? _l10n.filmstripCopy5 : _l10n.filmstripCopy6;

  /// Empty strip CTA that opens the Evening memory step.
  String get addTodayMemory => _l10n.filmstripCopy7;

  /// Offline cached strip banner.
  String get offlineMessage =>
      isMonth ? _l10n.filmstripCopy8 : _l10n.filmstripCopy9;

  /// Error face title.
  String get errorTitle =>
      isMonth ? _l10n.filmstripCopy10 : _l10n.filmstripCopy11;

  /// Error face recovery copy.
  String get errorMessage => _l10n.filmstripCopy12;

  /// Retry action.
  String get retry => _l10n.filmstripCopy13;

  /// Today marker label.
  String get today => _l10n.filmstripCopy14;

  /// Day sheet empty copy.
  String get emptyDay => _l10n.filmstripCopy15;

  /// Energy rating label.
  String get energyLabel => _l10n.filmstripCopy16;

  /// Focus rating label.
  String get focusLabel => _l10n.filmstripCopy17;

  /// Accessible rating label, e.g. "Energy 4 of 5".
  String rating(String label, int value) =>
      _l10n.filmstripCopy18(label, (value).toString());

  /// Honest photo-attached note (backend exposes the object key only).
  String get photoAttached => _l10n.filmstripCopy19;

  /// Photo semantic label.
  String get photoLabel => _l10n.filmstripCopy20;

  /// Close sheet action.
  String get close => _l10n.filmstripCopy21;
}
