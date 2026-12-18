//! `zakat_profiles` repository: persists the user's Hawl anchor date and
//! nisab threshold so the Zakat report survives app refreshes (T-API-04).
//! Every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::spiritual_relations::ports::{ZakatProfile, ZakatProfileRepository};
use lifeos_application::spiritual_relations::SpiritualError;
use rust_decimal::Decimal;
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed Zakat-profile adapter.
pub struct PgZakatProfileRepository {
    pool: PgPool,
}

impl PgZakatProfileRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct ZakatProfileRow {
    anchor_date: NaiveDate,
    nisab_egp: Decimal,
    updated_at: DateTime<Utc>,
}

impl ZakatProfileRow {
    fn into_profile(self) -> ZakatProfile {
        ZakatProfile {
            anchor_date: self.anchor_date,
            nisab_egp: self.nisab_egp,
            updated_at: self.updated_at,
        }
    }
}

#[async_trait]
impl ZakatProfileRepository for PgZakatProfileRepository {
    async fn get(&self, user_id: Uuid) -> Result<Option<ZakatProfile>, SpiritualError> {
        let row: Option<ZakatProfileRow> = sqlx::query_as(
            "SELECT anchor_date, nisab_egp, updated_at \
             FROM zakat_profiles WHERE user_id = $1::uuid",
        )
        .bind(user_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        Ok(row.map(ZakatProfileRow::into_profile))
    }

    async fn upsert(
        &self,
        user_id: Uuid,
        anchor_date: NaiveDate,
        nisab_egp: Decimal,
    ) -> Result<ZakatProfile, SpiritualError> {
        let row: ZakatProfileRow = sqlx::query_as(
            "INSERT INTO zakat_profiles (user_id, anchor_date, nisab_egp, updated_at) \
             VALUES ($1::uuid, $2, $3, NOW()) \
             ON CONFLICT (user_id) DO UPDATE SET \
                 anchor_date = EXCLUDED.anchor_date, \
                 nisab_egp = EXCLUDED.nisab_egp, \
                 updated_at = NOW() \
             RETURNING anchor_date, nisab_egp, updated_at",
        )
        .bind(user_id)
        .bind(anchor_date)
        .bind(nisab_egp)
        .fetch_one(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        Ok(row.into_profile())
    }
}
