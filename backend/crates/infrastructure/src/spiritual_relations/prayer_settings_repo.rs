//! `prayer_settings` repository: one row per user holding city/coordinates,
//! IANA timezone, calculation method and the location-consent flag
//! (T-API-04). Every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::spiritual_relations::ports::{
    PrayerSettings, PrayerSettingsRepository, PrayerSettingsUpdate,
};
use lifeos_application::spiritual_relations::SpiritualError;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed prayer-settings adapter.
pub struct PgPrayerSettingsRepository {
    pool: PgPool,
}

impl PgPrayerSettingsRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct PrayerSettingsRow {
    city: Option<String>,
    country: Option<String>,
    latitude: Option<f64>,
    longitude: Option<f64>,
    timezone: String,
    method: String,
    location_consent: bool,
    updated_at: DateTime<Utc>,
}

impl PrayerSettingsRow {
    fn into_settings(self) -> PrayerSettings {
        PrayerSettings {
            city: self.city,
            country: self.country,
            latitude: self.latitude,
            longitude: self.longitude,
            timezone: self.timezone,
            method: self.method,
            location_consent: self.location_consent,
            updated_at: self.updated_at,
        }
    }
}

#[async_trait]
impl PrayerSettingsRepository for PgPrayerSettingsRepository {
    async fn get(&self, user_id: Uuid) -> Result<Option<PrayerSettings>, SpiritualError> {
        let row: Option<PrayerSettingsRow> = sqlx::query_as(
            "SELECT city, country, latitude, longitude, timezone, method, \
                    location_consent, updated_at \
             FROM prayer_settings WHERE user_id = $1::uuid",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        Ok(row.map(PrayerSettingsRow::into_settings))
    }

    async fn upsert(
        &self,
        user_id: Uuid,
        update: &PrayerSettingsUpdate,
    ) -> Result<PrayerSettings, SpiritualError> {
        let row: PrayerSettingsRow = sqlx::query_as(
            "INSERT INTO prayer_settings \
                 (user_id, city, country, latitude, longitude, timezone, method, \
                  location_consent, updated_at) \
             VALUES ($1::uuid, $2, $3, $4, $5, $6, $7, $8, NOW()) \
             ON CONFLICT (user_id) DO UPDATE SET \
                 city = EXCLUDED.city, \
                 country = EXCLUDED.country, \
                 latitude = EXCLUDED.latitude, \
                 longitude = EXCLUDED.longitude, \
                 timezone = EXCLUDED.timezone, \
                 method = EXCLUDED.method, \
                 location_consent = EXCLUDED.location_consent, \
                 updated_at = NOW() \
             RETURNING city, country, latitude, longitude, timezone, method, \
                       location_consent, updated_at",
        )
        .bind(user_id)
        .bind(&update.city)
        .bind(&update.country)
        .bind(update.latitude)
        .bind(update.longitude)
        .bind(&update.timezone)
        .bind(&update.method)
        .bind(update.location_consent)
        .fetch_one(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        Ok(row.into_settings())
    }
}
