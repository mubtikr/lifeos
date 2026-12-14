/// Regional calculation standards for the offline prayer engine
/// (Doc 02 §6.2): Egypt → Egyptian General Authority of Survey (default),
/// North America → ISNA, Europe/UK → Muslim World League, Gulf → Umm al-Qura.
///
/// Parameters are the widely published conventions: Egyptian 19.5°/17.5°,
/// ISNA 15°/15°, MWL 18°/17°, Umm al-Qura 18.5° with Isha fixed at 90 minutes
/// after Maghrib (120 during Ramadan). Asr uses the Shafi'i shadow factor 1.0
/// for every method. This enum mirrors the Rust `CalculationMethod` 1:1 so the
/// two implementations can be pinned to one benchmark table (AC1).
library;

/// A supported regional prayer-time standard.
enum PrayerMethod {
  /// Egyptian General Authority of Survey — the default for Egypt.
  egyptian(
    slug: 'egyptian',
    fajrAngle: 19.5,
    ishaAngle: 17.5,
  ),

  /// Islamic Society of North America.
  isna(
    slug: 'isna',
    fajrAngle: 15,
    ishaAngle: 15,
  ),

  /// Muslim World League.
  mwl(
    slug: 'mwl',
    fajrAngle: 18,
    ishaAngle: 17,
  ),

  /// Umm al-Qura University, Makkah — Isha a fixed offset after Maghrib.
  ummAlQura(
    slug: 'umm_al_qura',
    fajrAngle: 18.5,
    ishaMinutesAfterMaghrib: 90,
  );

  const PrayerMethod({
    required this.slug,
    required this.fajrAngle,
    this.ishaAngle,
    this.ishaMinutesAfterMaghrib,
  });

  /// Stable lowercase wire slug (matches the Rust `slug()`).
  final String slug;

  /// Fajr twilight angle in degrees below the horizon.
  final double fajrAngle;

  /// Isha twilight angle; null when the method fixes Isha after Maghrib.
  final double? ishaAngle;

  /// Fixed minutes after Maghrib for Isha; null when angle-based.
  final int? ishaMinutesAfterMaghrib;

  /// Asr shadow factor (Shafi'i school).
  static const double asrShadowFactor = 1;

  /// Umm al-Qura's Ramadan Isha offset (minutes after Maghrib).
  static const int ummAlQuraRamadanIshaMinutes = 120;
}
