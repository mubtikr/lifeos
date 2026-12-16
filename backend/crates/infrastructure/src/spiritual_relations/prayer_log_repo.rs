//! `prayer_logs` repository for Module 6 (TASK-401, Doc 07 §2). Every
//! statement is tenanted on `user_id`; insertion is idempotent on the schema's
//! `UNIQUE (user_id, client_event_id)`.

use async_trait::async_trait;
use chrono::{DateTime, NaiveDate, Utc};
use lifeos_application::spiritual_relations::ports::{
    NewPrayerLog, PrayerLogInsertOutcome, PrayerLogRepository,
};
use lifeos_application::spiritual_relations::SpiritualError;
use lifeos_domain::spiritual_relations::{PrayerLog, PrayerLogStatus, PrayerName};
use sqlx::PgPool;
use uuid::Uuid;

/// SQLx-backed prayer-log adapter.
pub struct PgPrayerLogRepository {
    pool: PgPool,
}

impl PgPrayerLogRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct PrayerLogRow {
    id: Uuid,
    date: NaiveDate,
    prayer_name: String,
    status: String,
    created_at: DateTime<Utc>,
}

impl PrayerLogRow {
    fn into_log(self) -> Result<PrayerLog, SpiritualError> {
        let prayer_name = PrayerName::parse(&self.prayer_name).ok_or_else(|| {
            SpiritualError::store(format!(
                "unknown prayer_name in storage: {}",
                self.prayer_name
            ))
        })?;
        let status = PrayerLogStatus::parse(&self.status).ok_or_else(|| {
            SpiritualError::store(format!("unknown prayer status in storage: {}", self.status))
        })?;
        Ok(PrayerLog {
            id: self.id,
            date: self.date,
            prayer_name,
            status,
            created_at: self.created_at,
        })
    }
}

#[async_trait]
impl PrayerLogRepository for PgPrayerLogRepository {
    async fn insert(
        &self,
        user_id: Uuid,
        new: &NewPrayerLog,
    ) -> Result<PrayerLogInsertOutcome, SpiritualError> {
        let inserted: Option<PrayerLogRow> = sqlx::query_as(
            "INSERT INTO prayer_logs (user_id, date, prayer_name, status, client_event_id) \
             VALUES ($1::uuid, $2, $3, $4, $5) \
             ON CONFLICT (user_id, client_event_id) DO NOTHING \
             RETURNING id, date, prayer_name, status, created_at",
        )
        .bind(user_id)
        .bind(new.date)
        .bind(new.prayer_name.as_str())
        .bind(new.status.as_str())
        .bind(&new.client_event_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        if let Some(row) = inserted {
            return Ok(PrayerLogInsertOutcome {
                log: row.into_log()?,
                persisted: true,
            });
        }
        let existing: PrayerLogRow = sqlx::query_as(
            "SELECT id, date, prayer_name, status, created_at FROM prayer_logs \
             WHERE user_id = $1::uuid AND client_event_id = $2",
        )
        .bind(user_id)
        .bind(&new.client_event_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(SpiritualError::store)?
        .ok_or_else(|| {
            SpiritualError::store("prayer log replay could not be reloaded after conflict")
        })?;
        Ok(PrayerLogInsertOutcome {
            log: existing.into_log()?,
            persisted: false,
        })
    }

    async fn range(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<PrayerLog>, SpiritualError> {
        let rows: Vec<PrayerLogRow> = sqlx::query_as(
            "SELECT id, date, prayer_name, status, created_at FROM prayer_logs \
             WHERE user_id = $1::uuid AND date >= $2 AND date <= $3 \
             ORDER BY date ASC, created_at ASC, id ASC",
        )
        .bind(user_id)
        .bind(from)
        .bind(to)
        .fetch_all(&self.pool)
        .await
        .map_err(SpiritualError::store)?;
        rows.into_iter().map(PrayerLogRow::into_log).collect()
    }
}
