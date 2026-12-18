/// Egyptian city table for the offline prayer engine (TASK-102, D9).
///
/// Coordinates are public gazetteer constants (decimal degrees WGS-84). The
/// table is the honest offline data path while OS location acquisition is a
/// declared follow-up (Doc 07 §6.1 fallback mode) — no fabricated coordinates
/// ever reach production.
library;

/// A selectable city with its geographic position.
class LifeOsCity {
  /// Creates a city.
  const LifeOsCity({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.latitude,
    required this.longitude,
    this.utcOffsetSeconds = egyptUtcOffsetSeconds,
    this.observesEgyptDst = true,
  });

  /// Stable storage key.
  final String id;

  /// English display name (data, not UI copy).
  final String nameEn;

  /// Arabic display name (data, not UI copy).
  final String nameAr;

  /// Latitude in decimal degrees, positive north.
  final double latitude;

  /// Longitude in decimal degrees, positive east.
  final double longitude;

  /// The city's standard (winter) civil offset from UTC.
  final int utcOffsetSeconds;

  /// Whether the city follows Egypt's civil daylight-saving schedule.
  final bool observesEgyptDst;

  /// The city's civil offset at [instant] (UTC), including Egypt DST when
  /// active.
  int utcOffsetAt(DateTime instant) =>
      observesEgyptDst ? egyptUtcOffsetFor(instant) : utcOffsetSeconds;
}

/// Egypt's standard civil time offset (EET, UTC+02:00).
///
/// Egypt reinstated daylight saving time in 2023: clocks move to UTC+03:00
/// (EEST) at 00:00 on the last Friday of April and return to UTC+02:00 at
/// 00:00 on the last Friday of October (24:00 on the last Thursday). The
/// transition instants are the same in Arabic and Coptic civil calendars.
const int egyptUtcOffsetSeconds = 2 * 60 * 60;

/// Egypt's daylight-saving offset.
const int egyptDstOffsetSeconds = 60 * 60;

/// Egypt's first DST year after the post-2015 pause.
const int _egyptDstFirstYear = 2023;

/// True while Egypt daylight saving time is active at [instant].
bool isEgyptDstActive(DateTime instant) {
  final utc = instant.toUtc();
  if (utc.year < _egyptDstFirstYear) return false;
  final start = _egyptDstTransitionUtc(utc.year, month: 4, offsetHours: 2);
  final end = _egyptDstTransitionUtc(utc.year, month: 10, offsetHours: 3);
  return !utc.isBefore(start) && utc.isBefore(end);
}

/// Egypt's civil UTC offset (seconds) at [instant].
int egyptUtcOffsetFor(DateTime instant) =>
    egyptUtcOffsetSeconds +
    (isEgyptDstActive(instant) ? egyptDstOffsetSeconds : 0);

/// The UTC instant of the last-Friday 00:00 local transition in [month].
///
/// [offsetHours] is the offset in force immediately before the transition:
/// standard time (+02:00) for the April spring-forward and daylight time
/// (+03:00) for the October fall-back.
DateTime _egyptDstTransitionUtc(
  int year, {
  required int month,
  required int offsetHours,
}) {
  final lastDay = DateTime.utc(year, month + 1, 0);
  final daysSinceFriday = (lastDay.weekday - DateTime.friday + 7) % 7;
  final localMidnight = lastDay.subtract(Duration(days: daysSinceFriday));
  return localMidnight.subtract(Duration(hours: offsetHours));
}

/// Egypt's major cities, Cairo first (the Egyptian General Authority default).
const lifeOsCities = <LifeOsCity>[
  LifeOsCity(
    id: 'cairo',
    nameEn: 'Cairo',
    nameAr: 'القاهرة',
    latitude: 30.0444,
    longitude: 31.2357,
  ),
  LifeOsCity(
    id: 'damietta',
    nameEn: 'Damietta',
    nameAr: 'دمياط',
    latitude: 31.4175,
    longitude: 31.8144,
  ),
  LifeOsCity(
    id: 'alexandria',
    nameEn: 'Alexandria',
    nameAr: 'الإسكندرية',
    latitude: 31.2001,
    longitude: 29.9187,
  ),
  LifeOsCity(
    id: 'giza',
    nameEn: 'Giza',
    nameAr: 'الجيزة',
    latitude: 30.0131,
    longitude: 31.2089,
  ),
  LifeOsCity(
    id: 'mansoura',
    nameEn: 'Mansoura',
    nameAr: 'المنصورة',
    latitude: 31.0409,
    longitude: 31.3785,
  ),
  LifeOsCity(
    id: 'tanta',
    nameEn: 'Tanta',
    nameAr: 'طنطا',
    latitude: 30.7885,
    longitude: 31.0019,
  ),
  LifeOsCity(
    id: 'port_said',
    nameEn: 'Port Said',
    nameAr: 'بورسعيد',
    latitude: 31.2653,
    longitude: 32.3019,
  ),
  LifeOsCity(
    id: 'suez',
    nameEn: 'Suez',
    nameAr: 'السويس',
    latitude: 29.9668,
    longitude: 32.5498,
  ),
  LifeOsCity(
    id: 'luxor',
    nameEn: 'Luxor',
    nameAr: 'الأقصر',
    latitude: 25.6872,
    longitude: 32.6396,
  ),
  LifeOsCity(
    id: 'aswan',
    nameEn: 'Aswan',
    nameAr: 'أسوان',
    latitude: 24.0889,
    longitude: 32.8998,
  ),
];

/// Looks a city up by its stored id.
LifeOsCity? cityById(String? id) {
  for (final city in lifeOsCities) {
    if (city.id == id) return city;
  }
  return null;
}
