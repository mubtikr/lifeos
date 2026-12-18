/// Persisted prayer calculation method and prayer auto-pause consent
/// (T-W4-02).
///
/// Non-sensitive preferences live in the platform preference store beside the
/// chosen city (`prayer_location_store.dart`). Location sharing for the
/// server-side Adhan pause job is strictly opt-in: auto-pause and location
/// consent must both be true before any city coordinate is uploaded.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/spiritual/domain/prayer_method.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preference key for the chosen calculation standard.
const prayerMethodStorageKey = 'spiritual.prayer_method';

/// Preference key for the user's prayer auto-pause opt-in.
const prayerAutoPauseStorageKey = 'spiritual.prayer_auto_pause';

/// Preference key for the explicit city-coordinate sharing consent.
const prayerLocationConsentStorageKey = 'spiritual.prayer_location_consent';

/// The prayer settings the user controls.
class PrayerPreferences {
  /// Creates the preferences.
  const PrayerPreferences({
    this.method = PrayerMethod.egyptian,
    this.autoPauseEnabled = false,
    this.locationConsent = false,
  });

  /// Calculation standard used by the offline engine.
  final PrayerMethod method;

  /// Whether Laser Mode should pause automatically at Adhan.
  final bool autoPauseEnabled;

  /// Explicit consent to upload the chosen city's coordinates.
  final bool locationConsent;

  /// True only when auto-pause is on and consent was granted.
  bool get canSyncLocation => autoPauseEnabled && locationConsent;

  /// Returns a copy with the given fields replaced.
  PrayerPreferences copyWith({
    PrayerMethod? method,
    bool? autoPauseEnabled,
    bool? locationConsent,
  }) => PrayerPreferences(
    method: method ?? this.method,
    autoPauseEnabled: autoPauseEnabled ?? this.autoPauseEnabled,
    locationConsent: locationConsent ?? this.locationConsent,
  );
}

/// Loads and persists [PrayerPreferences].
class PrayerPreferencesController extends AsyncNotifier<PrayerPreferences> {
  @override
  Future<PrayerPreferences> build() async {
    final prefs = await SharedPreferences.getInstance();
    return PrayerPreferences(
      method: _parseMethod(prefs.getString(prayerMethodStorageKey)),
      autoPauseEnabled: prefs.getBool(prayerAutoPauseStorageKey) ?? false,
      locationConsent: prefs.getBool(prayerLocationConsentStorageKey) ?? false,
    );
  }

  PrayerPreferences get _current => state.value ?? const PrayerPreferences();

  /// Persists the calculation standard.
  Future<void> setMethod(PrayerMethod method) async {
    state = AsyncData(_current.copyWith(method: method));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prayerMethodStorageKey, method.slug);
  }

  /// Persists the prayer auto-pause opt-in.
  Future<void> setAutoPauseEnabled(bool enabled) async {
    state = AsyncData(_current.copyWith(autoPauseEnabled: enabled));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prayerAutoPauseStorageKey, enabled);
  }

  /// Records or revokes the explicit city-coordinate sharing consent.
  Future<void> setLocationConsent(bool granted) async {
    state = AsyncData(_current.copyWith(locationConsent: granted));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prayerLocationConsentStorageKey, granted);
  }

  /// Turns auto-pause off and revokes location sharing together.
  Future<void> disableAutoPause() async {
    state = AsyncData(
      _current.copyWith(autoPauseEnabled: false, locationConsent: false),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prayerAutoPauseStorageKey, false);
    await prefs.setBool(prayerLocationConsentStorageKey, false);
    await prefs.remove(prayerLocationConsentStorageKey);
  }
}

PrayerMethod _parseMethod(String? raw) {
  for (final method in PrayerMethod.values) {
    if (method.slug == raw) return method;
  }
  return PrayerMethod.egyptian;
}

/// The prayer preferences over the platform preference store.
final prayerPreferencesProvider =
    AsyncNotifierProvider<PrayerPreferencesController, PrayerPreferences>(
      PrayerPreferencesController.new,
    );
