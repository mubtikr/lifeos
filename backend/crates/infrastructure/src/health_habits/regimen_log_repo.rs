//! `regimen_logs` repository for the smart medication protocol engine
//! (TASK-304A, Doc 07 §2); every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::health_habits::ports::{
    NewRegimenLog, RegimenLogInsertOutcome, RegimenLogRepository, RegimenLogWriteOutcome,
    StockDecrement,
};
use lifeos_application::health_habits::HealthError;
use lifeos_domain::health_habits::{RegimenLog, RegimenLogStatus, DEFAULT_REFILL_THRESHOLD_DAYS};
use sqlx::{PgConnection, PgPool};
use uuid::Uuid;

/// SQLx-backed regimen-log adapter, tenanted on every statement.
pub struct PgRegimenLogRepository {
    pool: PgPool,
}

impl PgRegimenLogRepository {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(sqlx::FromRow)]
struct RegimenLogRow {
    id: Uuid,
    regimen_id: Uuid,
    scheduled_for: DateTime<Utc>,
    taken_at: Option<DateTime<Utc>>,
    status: String,
    shifted_by_conflict: bool,
    notes: Option<String>,
    client_event_id: String,
}

impl TryFrom<RegimenLogRow> for RegimenLog {
    type Error = HealthError;

    fn try_from(row: RegimenLogRow) -> Result<Self, Self::Error> {
        let status = RegimenLogStatus::parse(&row.status).ok_or_else(|| {
            HealthError::store(format!(
                "unknown regimen log status in storage: {}",
                row.status
            ))
        })?;
        Ok(Self {
            id: row.id,
            regimen_id: row.regimen_id,
            scheduled_for: row.scheduled_for,
            taken_at: row.taken_at,
            status,
            shifted_by_conflict: row.shifted_by_conflict,
            notes: row.notes,
            client_event_id: row.client_event_id,
        })
    }
}

async fn acquire_stock_lock(conn: &mut PgConnection, user_id: Uuid) -> Result<(), HealthError> {
    let key = format!("regimen_stock:{user_id}");
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(key)
        .execute(&mut *conn)
        .await
        .map_err(HealthError::store)?;
    Ok(())
}

#[async_trait]
impl RegimenLogRepository for PgRegimenLogRepository {
    async fn insert(
        &self,
        user_id: Uuid,
        log: &NewRegimenLog,
    ) -> Result<RegimenLogInsertOutcome, HealthError> {
        let inserted: Option<RegimenLogRow> = sqlx::query_as(
            "INSERT INTO regimen_logs (user_id, regimen_id, scheduled_for, taken_at, status, shifted_by_conflict, notes, client_event_id) VALUES ($1::uuid, $2::uuid, $3, $4, $5, $6, $7, $8) ON CONFLICT (user_id, client_event_id) DO NOTHING RETURNING id, regimen_id, scheduled_for, taken_at, status, shifted_by_conflict, notes, client_event_id",
        )
        .bind(user_id)
        .bind(log.regimen_id)
        .bind(log.scheduled_for)
        .bind(log.taken_at)
        .bind(log.status.as_str())
        .bind(log.shifted_by_conflict)
        .bind(log.notes.as_deref())
        .bind(&log.client_event_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        if let Some(row) = inserted {
            return Ok(RegimenLogInsertOutcome {
                persisted: true,
                log: RegimenLog::try_from(row)?,
            });
        }
        let existing = self
            .find_by_client_event(user_id, &log.client_event_id)
            .await?
            .ok_or_else(|| HealthError::store("regimen log conflict without a stored row"))?;
        Ok(RegimenLogInsertOutcome {
            persisted: false,
            log: existing,
        })
    }

    async fn find_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<RegimenLog>, HealthError> {
        let row: Option<RegimenLogRow> = sqlx::query_as(
            "SELECT id, regimen_id, scheduled_for, taken_at, status, shifted_by_conflict, notes, client_event_id FROM regimen_logs WHERE user_id = $1::uuid AND client_event_id = $2",
        )
        .bind(user_id)
        .bind(client_event_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        row.map(RegimenLog::try_from).transpose()
    }

    async fn list_for_range(
        &self,
        user_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<Vec<RegimenLog>, HealthError> {
        let rows: Vec<RegimenLogRow> = sqlx::query_as(
            "SELECT id, regimen_id, scheduled_for, taken_at, status, shifted_by_conflict, notes, client_event_id FROM regimen_logs WHERE user_id = $1::uuid AND scheduled_for >= $2 AND scheduled_for < $3 ORDER BY scheduled_for ASC, id ASC",
        )
        .bind(user_id)
        .bind(from)
        .bind(to)
        .fetch_all(&self.pool)
        .await
        .map_err(HealthError::store)?;
        rows.into_iter().map(RegimenLog::try_from).collect()
    }

    async fn update_schedule(
        &self,
        user_id: Uuid,
        log_id: Uuid,
        new_scheduled_for: DateTime<Utc>,
    ) -> Result<bool, HealthError> {
        let updated: Option<(Uuid,)> = sqlx::query_as(
            "UPDATE regimen_logs SET scheduled_for = $3, shifted_by_conflict = TRUE \
             WHERE user_id = $1::uuid AND id = $2::uuid RETURNING id",
        )
        .bind(user_id)
        .bind(log_id)
        .bind(new_scheduled_for)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(updated.is_some())
    }

    async fn has_log_in_range(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        from: DateTime<Utc>,
        to: DateTime<Utc>,
    ) -> Result<bool, HealthError> {
        let found: Option<(bool,)> = sqlx::query_as(
            "SELECT EXISTS(SELECT 1 FROM regimen_logs \
             WHERE user_id = $1::uuid AND regimen_id = $2::uuid \
             AND scheduled_for >= $3 AND scheduled_for < $4)",
        )
        .bind(user_id)
        .bind(regimen_id)
        .bind(from)
        .bind(to)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(found.is_some_and(|(exists,)| exists))
    }

    async fn insert_with_stock(
        &self,
        user_id: Uuid,
        log: &NewRegimenLog,
        decrement_stock: bool,
        ripple_updates: &[(Uuid, DateTime<Utc>)],
    ) -> Result<RegimenLogWriteOutcome, HealthError> {
        let mut tx = self.pool.begin().await.map_err(HealthError::store)?;
        acquire_stock_lock(&mut tx, user_id).await?;
        let inserted: Option<RegimenLogRow> = sqlx::query_as(
            "INSERT INTO regimen_logs (user_id, regimen_id, scheduled_for, taken_at, status, shifted_by_conflict, notes, client_event_id) VALUES ($1::uuid, $2::uuid, $3, $4, $5, $6, $7, $8) ON CONFLICT (user_id, client_event_id) DO NOTHING RETURNING id, regimen_id, scheduled_for, taken_at, status, shifted_by_conflict, notes, client_event_id",
        )
        .bind(user_id)
        .bind(log.regimen_id)
        .bind(log.scheduled_for)
        .bind(log.taken_at)
        .bind(log.status.as_str())
        .bind(log.shifted_by_conflict)
        .bind(log.notes.as_deref())
        .bind(&log.client_event_id)
        .fetch_optional(&mut *tx)
        .await
        .map_err(HealthError::store)?;
        let Some(inserted_row) = inserted else {
            let existing: Option<RegimenLogRow> = sqlx::query_as(
                "SELECT id, regimen_id, scheduled_for, taken_at, status, shifted_by_conflict, notes, client_event_id FROM regimen_logs WHERE user_id = $1::uuid AND client_event_id = $2",
            )
            .bind(user_id)
            .bind(&log.client_event_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(HealthError::store)?;
            let existing = existing
                .ok_or_else(|| HealthError::store("regimen log conflict without a stored row"))?;
            let stored = RegimenLog::try_from(existing)?;
            tx.commit().await.map_err(HealthError::store)?;
            return Ok(RegimenLogWriteOutcome {
                persisted: false,
                log: stored,
                stock: None,
                previous_pills_remaining: None,
            });
        };
        let created = RegimenLog::try_from(inserted_row)?;
        let mut stock = None;
        let mut previous_pills_remaining = None;
        if decrement_stock {
            let row: Option<(Option<i16>, Option<i16>)> = sqlx::query_as(
                "SELECT pills_remaining, refill_threshold_days FROM health_regimens \
                 WHERE user_id = $1::uuid AND id = $2::uuid FOR UPDATE",
            )
            .bind(user_id)
            .bind(log.regimen_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(HealthError::store)?;
            if let Some((pills, threshold)) = row {
                previous_pills_remaining = pills;
                let threshold = threshold.unwrap_or(DEFAULT_REFILL_THRESHOLD_DAYS).max(0);
                let remaining = pills.map(|current| if current > 0 { current - 1 } else { 0 });
                if let Some(next) = remaining {
                    sqlx::query(
                        "UPDATE health_regimens SET pills_remaining = $3, updated_at = NOW() \
                         WHERE user_id = $1::uuid AND id = $2::uuid",
                    )
                    .bind(user_id)
                    .bind(log.regimen_id)
                    .bind(next)
                    .execute(&mut *tx)
                    .await
                    .map_err(HealthError::store)?;
                }
                stock = Some(StockDecrement {
                    pills_remaining: remaining,
                    refill_threshold_days: threshold,
                    refill_due: remaining.is_some_and(|value| value <= threshold),
                });
            }
        }
        for (log_id, new_scheduled_for) in ripple_updates {
            sqlx::query(
                "UPDATE regimen_logs SET scheduled_for = $3, shifted_by_conflict = TRUE \
                 WHERE user_id = $1::uuid AND id = $2::uuid",
            )
            .bind(user_id)
            .bind(*log_id)
            .bind(*new_scheduled_for)
            .execute(&mut *tx)
            .await
            .map_err(HealthError::store)?;
        }
        tx.commit().await.map_err(HealthError::store)?;
        Ok(RegimenLogWriteOutcome {
            persisted: true,
            log: created,
            stock,
            previous_pills_remaining,
        })
    }

    async fn delete(
        &self,
        user_id: Uuid,
        regimen_id: Uuid,
        log_id: Uuid,
    ) -> Result<bool, HealthError> {
        let deleted: Option<(Uuid,)> = sqlx::query_as(
            "DELETE FROM regimen_logs WHERE user_id = $1::uuid AND regimen_id = $2::uuid AND id = $3::uuid RETURNING id",
        )
        .bind(user_id)
        .bind(regimen_id)
        .bind(log_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(HealthError::store)?;
        Ok(deleted.is_some())
    }
}
