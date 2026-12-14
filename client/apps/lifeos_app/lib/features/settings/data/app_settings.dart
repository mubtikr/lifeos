import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_settings.g.dart';

/// Encrypted-cache keys for the appearance/language/first-run preferences.
/// They ride the existing key/value cache (Doc 06 §3.1-14) — no new table.
/// Cache key for the System / Light / Dark choice.
const themeModeStorageKey = 'settings.theme_mode';

/// Cache key for the System / English / العربية choice.
const localeStorageKey = 'settings.locale';

/// Cache key recording that the introduction screen has been completed.
const firstRunStorageKey = 'settings.first_run_complete';

/// Persisted language preference: follow the system, or an explicit override.
enum LocalePreference {
  /// Follow the device locale (English fallback for unsupported languages).
  system(null),

  /// English (LTR).
  english(Locale('en')),

  /// Arabic (full RTL).
  arabic(Locale('ar'));

  const LocalePreference(this.locale);

  /// The resolved locale, or null to follow the system.
  final Locale? locale;
}

/// Persisted first-run state: appearance, language and whether the
/// introduction screen has been completed.
@immutable
class AppSettingsState {
  /// Creates the state; defaults are the task's first-run defaults
  /// (TASK-009 context 2/3): system theme, system locale, intro pending.
  const AppSettingsState({
    this.themeMode = ThemeMode.system,
    this.localePreference = LocalePreference.system,
    this.firstRunComplete = false,
  });

  /// System / Light / Dark (Doc 09 v3.7-1: system by default).
  final ThemeMode themeMode;

  /// System / English / Arabic (Doc 09 v3.7-1: system by default).
  final LocalePreference localePreference;

  /// True once the introduction's "Get started" has been used.
  final bool firstRunComplete;

  /// Returns a copy with the given fields replaced.
  AppSettingsState copyWith({
    ThemeMode? themeMode,
    LocalePreference? localePreference,
    bool? firstRunComplete,
  }) => AppSettingsState(
    themeMode: themeMode ?? this.themeMode,
    localePreference: localePreference ?? this.localePreference,
    firstRunComplete: firstRunComplete ?? this.firstRunComplete,
  );
}

/// Appearance, language and first-run persistence.
///
/// Read once before the first frame in `main()` so the stored choices apply
/// with no flash (TASK-009 context 2); every setter writes the choice to the
/// encrypted cache and updates the in-memory state immediately so the
/// `MaterialApp` rebuilds on the spot (AC 3, AC 6).
@Riverpod(keepAlive: true)
class AppSettings extends _$AppSettings {
  @override
  Future<AppSettingsState> build() async {
    final db = await ref.watch(lifeOsDatabaseProvider.future);
    final theme = await db.readPayload(themeModeStorageKey);
    final locale = await db.readPayload(localeStorageKey);
    final firstRun = await db.readPayload(firstRunStorageKey);
    return AppSettingsState(
      themeMode: _parseThemeMode(theme),
      localePreference: _parseLocalePreference(locale),
      firstRunComplete: firstRun == 'true',
    );
  }

  /// Applies and persists the appearance choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    _update((current) => current.copyWith(themeMode: mode));
    final db = await ref.read(lifeOsDatabaseProvider.future);
    await db.writePayload(themeModeStorageKey, _themeModeValue(mode));
  }

  /// Applies and persists the language choice.
  Future<void> setLocalePreference(LocalePreference preference) async {
    _update((current) => current.copyWith(localePreference: preference));
    final db = await ref.read(lifeOsDatabaseProvider.future);
    await db.writePayload(localeStorageKey, _localePreferenceValue(preference));
  }

  /// Marks the introduction screen as completed (first-run gate).
  Future<void> completeFirstRun() async {
    _update((current) => current.copyWith(firstRunComplete: true));
    final db = await ref.read(lifeOsDatabaseProvider.future);
    await db.writePayload(firstRunStorageKey, 'true');
  }

  void _update(AppSettingsState Function(AppSettingsState current) change) {
    final current = state.value ?? const AppSettingsState();
    state = AsyncData(change(current));
  }
}

ThemeMode _parseThemeMode(String? raw) => switch (raw) {
  'light' => ThemeMode.light,
  'dark' => ThemeMode.dark,
  _ => ThemeMode.system,
};

String _themeModeValue(ThemeMode mode) => switch (mode) {
  ThemeMode.light => 'light',
  ThemeMode.dark => 'dark',
  ThemeMode.system => 'system',
};

LocalePreference _parseLocalePreference(String? raw) => switch (raw) {
  'en' => LocalePreference.english,
  'ar' => LocalePreference.arabic,
  _ => LocalePreference.system,
};

String _localePreferenceValue(LocalePreference preference) =>
    switch (preference) {
      LocalePreference.english => 'en',
      LocalePreference.arabic => 'ar',
      LocalePreference.system => 'system',
    };
