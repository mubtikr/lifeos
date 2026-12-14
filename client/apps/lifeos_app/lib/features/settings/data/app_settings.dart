import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'app_settings.g.dart';

/// Preference keys for appearance, language and the first-run flag.
///
/// These are non-sensitive UI preferences, so they live in the platform
/// preference store (NSUserDefaults / SharedPreferences) rather than behind
/// the Keychain-protected cache: theme and language must be readable before
/// the first frame on every platform, and a slow or unavailable Keychain must
/// never block launch (Doc 01 §8-3). Tokens and user data keep their encrypted
/// Drift/Keychain path (Doc 06 §2.4).
const themeModeStorageKey = 'settings.theme_mode';

/// Preference key for the System / English / العربية choice.
const localeStorageKey = 'settings.locale';

/// Preference key recording that the introduction screen has been completed.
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
/// platform preference store and updates the in-memory state immediately so
/// the `MaterialApp` rebuilds on the spot (AC 3, AC 6).
@Riverpod(keepAlive: true)
class AppSettings extends _$AppSettings {
  @override
  Future<AppSettingsState> build() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettingsState(
      themeMode: _parseThemeMode(prefs.getString(themeModeStorageKey)),
      localePreference: _parseLocalePreference(
        prefs.getString(localeStorageKey),
      ),
      firstRunComplete: prefs.getBool(firstRunStorageKey) ?? false,
    );
  }

  /// Applies and persists the appearance choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    _update((current) => current.copyWith(themeMode: mode));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(themeModeStorageKey, _themeModeValue(mode));
  }

  /// Applies and persists the language choice.
  Future<void> setLocalePreference(LocalePreference preference) async {
    _update((current) => current.copyWith(localePreference: preference));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      localeStorageKey,
      _localePreferenceValue(preference),
    );
  }

  /// Marks the introduction screen as completed (first-run gate).
  Future<void> completeFirstRun() async {
    _update((current) => current.copyWith(firstRunComplete: true));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(firstRunStorageKey, true);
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
