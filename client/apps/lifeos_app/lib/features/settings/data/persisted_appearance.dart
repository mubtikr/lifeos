/// Reads the persisted appearance + language preferences for secondary
/// Flutter engines (macOS Menu Bar popover, Drift Interceptor banner).
///
/// The main engine owns writes through `AppSettings`; secondary engines open
/// their own `SharedPreferences` instance (the plugin is registered per
/// engine) and read the same keys so the popover and banner always match the
/// app's theme and language (Doc 09 v3.7-1; T-W7-03).
library;

import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Immutable snapshot of the persisted appearance/language choices.
@immutable
class PersistedAppearance {
  /// Creates the snapshot.
  const PersistedAppearance({required this.themeMode, required this.locale});

  /// System + system defaults (used when no preference is stored).
  const PersistedAppearance.defaults()
    : themeMode = ThemeMode.system,
      locale = null;

  /// System / Light / Dark.
  final ThemeMode themeMode;

  /// Explicit locale override, or `null` to follow the system.
  final Locale? locale;

  /// Reads the choices from the platform preference store.
  ///
  /// Never throws: an unavailable preference store falls back to defaults so
  /// a secondary engine always paints a first frame.
  static Future<PersistedAppearance> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return PersistedAppearance(
        themeMode: switch (prefs.getString(themeModeStorageKey)) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        locale: switch (prefs.getString(localeStorageKey)) {
          'en' => const Locale('en'),
          'ar' => const Locale('ar'),
          _ => null,
        },
      );
    } on Object {
      return const PersistedAppearance.defaults();
    }
  }

  /// Resolves the concrete locale for a secondary engine: explicit override
  /// first, then the first supported device locale (`en` / `ar`), then English.
  Locale resolveLocale(List<Locale> deviceLocales) {
    final stored = locale;
    if (stored != null) return stored;
    for (final candidate in deviceLocales) {
      if (candidate.languageCode == 'ar') return const Locale('ar');
      if (candidate.languageCode == 'en') return const Locale('en');
    }
    return const Locale('en');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PersistedAppearance &&
          other.themeMode == themeMode &&
          other.locale == locale;

  @override
  int get hashCode => Object.hash(themeMode, locale);
}
