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

  /// The city's fixed civil offset from UTC (Egypt is UTC+02:00 all year).
  final int utcOffsetSeconds;
}

/// Egypt's fixed civil time offset (EET): no DST since 2015 in this schedule.
const int egyptUtcOffsetSeconds = 2 * 60 * 60;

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
