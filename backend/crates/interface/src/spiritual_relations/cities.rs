//! Curated prayer-time city catalog for `GET /api/v1/spiritual/cities?q=`.
//!
//! Each city maps to an IANA timezone (so DST is resolved at compute time)
//! and a default regional calculation method from Doc 02 §6.2.

/// One curated city seed.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct CitySeed {
    /// English display name.
    pub name: &'static str,
    /// Arabic display name.
    pub name_ar: &'static str,
    /// English country name.
    pub country: &'static str,
    /// ISO 3166-1 alpha-2 country code.
    pub country_code: &'static str,
    /// Latitude in decimal degrees.
    pub latitude: f64,
    /// Longitude in decimal degrees.
    pub longitude: f64,
    /// IANA timezone name.
    pub timezone: &'static str,
    /// Default calculation method key.
    pub method: &'static str,
}

/// Built-in city catalog.
pub const CITY_CATALOG: &[CitySeed] = &[
    CitySeed {
        name: "Cairo",
        name_ar: "القاهرة",
        country: "Egypt",
        country_code: "EG",
        latitude: 30.0444,
        longitude: 31.2357,
        timezone: "Africa/Cairo",
        method: "egyptian",
    },
    CitySeed {
        name: "Alexandria",
        name_ar: "الإسكندرية",
        country: "Egypt",
        country_code: "EG",
        latitude: 31.2001,
        longitude: 29.9187,
        timezone: "Africa/Cairo",
        method: "egyptian",
    },
    CitySeed {
        name: "Giza",
        name_ar: "الجيزة",
        country: "Egypt",
        country_code: "EG",
        latitude: 30.0131,
        longitude: 31.2089,
        timezone: "Africa/Cairo",
        method: "egyptian",
    },
    CitySeed {
        name: "Mansoura",
        name_ar: "المنصورة",
        country: "Egypt",
        country_code: "EG",
        latitude: 31.0409,
        longitude: 31.3785,
        timezone: "Africa/Cairo",
        method: "egyptian",
    },
    CitySeed {
        name: "Aswan",
        name_ar: "أسوان",
        country: "Egypt",
        country_code: "EG",
        latitude: 24.0889,
        longitude: 32.8998,
        timezone: "Africa/Cairo",
        method: "egyptian",
    },
    CitySeed {
        name: "Makkah",
        name_ar: "مكة المكرمة",
        country: "Saudi Arabia",
        country_code: "SA",
        latitude: 21.4225,
        longitude: 39.8262,
        timezone: "Asia/Riyadh",
        method: "umm_al_qura",
    },
    CitySeed {
        name: "Madinah",
        name_ar: "المدينة المنورة",
        country: "Saudi Arabia",
        country_code: "SA",
        latitude: 24.4672,
        longitude: 39.6111,
        timezone: "Asia/Riyadh",
        method: "umm_al_qura",
    },
    CitySeed {
        name: "Riyadh",
        name_ar: "الرياض",
        country: "Saudi Arabia",
        country_code: "SA",
        latitude: 24.7136,
        longitude: 46.6753,
        timezone: "Asia/Riyadh",
        method: "umm_al_qura",
    },
    CitySeed {
        name: "Jeddah",
        name_ar: "جدة",
        country: "Saudi Arabia",
        country_code: "SA",
        latitude: 21.4858,
        longitude: 39.1925,
        timezone: "Asia/Riyadh",
        method: "umm_al_qura",
    },
    CitySeed {
        name: "Dubai",
        name_ar: "دبي",
        country: "United Arab Emirates",
        country_code: "AE",
        latitude: 25.2048,
        longitude: 55.2708,
        timezone: "Asia/Dubai",
        method: "umm_al_qura",
    },
    CitySeed {
        name: "Abu Dhabi",
        name_ar: "أبو ظبي",
        country: "United Arab Emirates",
        country_code: "AE",
        latitude: 24.4539,
        longitude: 54.3773,
        timezone: "Asia/Dubai",
        method: "umm_al_qura",
    },
    CitySeed {
        name: "Doha",
        name_ar: "الدوحة",
        country: "Qatar",
        country_code: "QA",
        latitude: 25.2854,
        longitude: 51.531,
        timezone: "Asia/Qatar",
        method: "umm_al_qura",
    },
    CitySeed {
        name: "Kuwait City",
        name_ar: "مدينة الكويت",
        country: "Kuwait",
        country_code: "KW",
        latitude: 29.3759,
        longitude: 47.9774,
        timezone: "Asia/Kuwait",
        method: "umm_al_qura",
    },
    CitySeed {
        name: "Istanbul",
        name_ar: "إسطنبول",
        country: "Turkey",
        country_code: "TR",
        latitude: 41.0082,
        longitude: 28.9784,
        timezone: "Europe/Istanbul",
        method: "mwl",
    },
    CitySeed {
        name: "London",
        name_ar: "لندن",
        country: "United Kingdom",
        country_code: "GB",
        latitude: 51.5074,
        longitude: -0.1278,
        timezone: "Europe/London",
        method: "mwl",
    },
    CitySeed {
        name: "Manchester",
        name_ar: "مانشستر",
        country: "United Kingdom",
        country_code: "GB",
        latitude: 53.4808,
        longitude: -2.2426,
        timezone: "Europe/London",
        method: "mwl",
    },
    CitySeed {
        name: "New York",
        name_ar: "نيويورك",
        country: "United States",
        country_code: "US",
        latitude: 40.7128,
        longitude: -74.006,
        timezone: "America/New_York",
        method: "isna",
    },
    CitySeed {
        name: "Chicago",
        name_ar: "شيكاغو",
        country: "United States",
        country_code: "US",
        latitude: 41.8781,
        longitude: -87.6298,
        timezone: "America/Chicago",
        method: "isna",
    },
    CitySeed {
        name: "Kuala Lumpur",
        name_ar: "كوالالمبور",
        country: "Malaysia",
        country_code: "MY",
        latitude: 3.139,
        longitude: 101.6869,
        timezone: "Asia/Kuala_Lumpur",
        method: "mwl",
    },
];

/// Filters the catalog by case-insensitive substring on English/Arabic name,
/// country, or ISO country code. An empty query returns every city.
#[must_use]
pub fn search(query: Option<&str>) -> Vec<&'static CitySeed> {
    let needle = query.map(str::trim).unwrap_or("").to_lowercase();
    CITY_CATALOG
        .iter()
        .filter(|city| {
            if needle.is_empty() {
                return true;
            }
            city.name.to_lowercase().contains(&needle)
                || city.name_ar.contains(needle.as_str())
                || city.country.to_lowercase().contains(&needle)
                || city.country_code.to_lowercase().contains(&needle)
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn search_matches_english_arabic_and_country_code() {
        assert!(search(Some("cairo"))
            .iter()
            .any(|city| city.name == "Cairo"));
        assert!(search(Some("القاهرة"))
            .iter()
            .any(|city| city.name == "Cairo"));
        assert!(search(Some("sa"))
            .iter()
            .all(|city| city.country_code == "SA"));
        assert_eq!(search(None).len(), CITY_CATALOG.len());
        assert!(search(Some("zzz")).is_empty());
    }
}
