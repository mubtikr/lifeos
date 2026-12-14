/// Persisted prayer city selection (TASK-102, D9).
///
/// The choice is a non-sensitive UI preference, so it lives in the platform
/// preference store beside the appearance/language keys (`app_settings.dart`
/// precedent) — readable before the first frame, no Keychain dependency.
library;

import 'package:lifeos_app/features/spiritual/data/egypt_cities.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'prayer_location_store.g.dart';

/// Preference key for the chosen prayer city.
const prayerCityStorageKey = 'spiritual.prayer_city';

/// The user's chosen city, or null until they pick one.
@Riverpod(keepAlive: true)
class SelectedPrayerCity extends _$SelectedPrayerCity {
  @override
  Future<LifeOsCity?> build() async {
    final prefs = await SharedPreferences.getInstance();
    return cityById(prefs.getString(prayerCityStorageKey));
  }

  /// Persists and applies [city].
  Future<void> select(LifeOsCity city) async {
    state = AsyncData(city);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prayerCityStorageKey, city.id);
  }

  /// Clears the selection (returns the card to its empty state).
  Future<void> clear() async {
    state = const AsyncData(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prayerCityStorageKey);
  }
}
