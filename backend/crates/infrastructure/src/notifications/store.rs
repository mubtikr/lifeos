//! Tenanted Postgres adapters for the notification log and anti-nagging state.
//!
//! Every statement binds `user_id` (Doc 06 §2.4, Doc 07 §5.2). Runtime
//! `sqlx::query*` calls, matching the workspace (no `query!` macros).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::notifications::{
    DeviceToken, DeviceTokenReader, LaserStateProvider, NewNotification, NotificationError,
    NotificationRecord, NotificationStatus, NotificationStore, NudgeState, NudgeStateStore,
};
use lifeos_domain::notifications::{advance_cooldown, CooldownUpdate, NotificationCategory, Tier};
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

/// Postgres-backed notification store.
pub struct PgNotificationStore {
    pool: PgPool,
}

impl PgNotificationStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(FromRow)]
struct NotificationRow {
    id: Uuid,
    user_id: Uuid,
    event_name: String,
    tier: i16,
    category: String,
    title: String,
    body: String,
    payload: serde_json::Value,
    status: String,
    deliver_at: Option<DateTime<Utc>>,
    updated_at: DateTime<Utc>,
}

impl TryFrom<NotificationRow> for NotificationRecord {
    type Error = NotificationError;

    fn try_from(row: NotificationRow) -> Result<Self, Self::Error> {
        Ok(Self {
            id: row.id,
            user_id: row.user_id,
            event_name: row.event_name,
            tier: Tier::from_i16(row.tier)
                .ok_or_else(|| NotificationError::Store("invalid tier".to_owned()))?,
            category: NotificationCategory::from_wire(&row.category)
                .ok_or_else(|| NotificationError::Store("invalid category".to_owned()))?,
            title: row.title,
            body: row.body,
            payload: row.payload,
            status: NotificationStatus::from_wire(&row.status)
                .ok_or_else(|| NotificationError::Store("invalid status".to_owned()))?,
            deliver_at: row.deliver_at,
            updated_at: row.updated_at,
        })
    }
}

const RECORD_COLUMNS: &str =
    "id, user_id, event_name, tier, category, title, body, payload, status, deliver_at, updated_at";

#[async_trait]
impl NotificationStore for PgNotificationStore {
    async fn insert(&self, new: &NewNotification) -> Result<Option<Uuid>, NotificationError> {
        sqlx::query_scalar::<_, Uuid>(
            "INSERT INTO notifications \
             (user_id, idempotency_key, event_name, tier, category, title, body, payload, status, deliver_at) \
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10) \
             ON CONFLICT (user_id, idempotency_key) DO NOTHING \
             RETURNING id",
        )
        .bind(new.user_id)
        .bind(&new.idempotency_key)
        .bind(&new.event_name)
        .bind(new.tier.as_i16())
        .bind(new.category.as_str())
        .bind(&new.title)
        .bind(&new.body)
        .bind(&new.payload)
        .bind(new.status.as_str())
        .bind(new.deliver_at)
        .fetch_optional(&self.pool)
        .await

        .map_err(|error| NotificationError::Store(error.to_string()))
    }

    async fn find_by_idempotency(
        &self,
        user_id: Uuid,
        idempotency_key: &str,
    ) -> Result<Option<NotificationRecord>, NotificationError> {
        let row = sqlx::query_as::<_, NotificationRow>(sqlx::AssertSqlSafe(format!(
            "SELECT {RECORD_COLUMNS} FROM notifications \
             WHERE user_id = $1 AND idempotency_key = $2"
        )))
        .bind(user_id)
        .bind(idempotency_key)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        row.map(NotificationRecord::try_from).transpose()
    }

    async fn timezone(&self, user_id: Uuid) -> Result<String, NotificationError> {
        sqlx::query_scalar::<_, String>("SELECT timezone FROM users WHERE id = $1")
            .bind(user_id)
            .fetch_optional(&self.pool)
            .await
            .map_err(|error| NotificationError::Store(error.to_string()))?
            .ok_or_else(|| NotificationError::Store("user not found".to_owned()))
    }

    async fn capped_nudges_sent_today(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<u32, NotificationError> {
        let count = sqlx::query_scalar::<_, i64>(
            "SELECT COUNT(*) FROM notifications n \
             JOIN users u ON u.id = n.user_id \
             WHERE n.user_id = $1 AND n.tier = 2 \
               AND n.category NOT IN ('prayer', 'transactional') \
               AND n.status = 'delivered' AND n.delivered_at IS NOT NULL \
               AND (n.delivered_at AT TIME ZONE u.timezone)::date = ($2 AT TIME ZONE u.timezone)::date",
        )
        .bind(user_id)
        .bind(now)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        Ok(u32::try_from(count).unwrap_or(u32::MAX))
    }

    async fn load_due_digest(
        &self,
        user_id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<Vec<NotificationRecord>, NotificationError> {
        let rows = sqlx::query_as::<_, NotificationRow>(sqlx::AssertSqlSafe(format!(
            "SELECT {RECORD_COLUMNS} FROM notifications \
             WHERE user_id = $1 \
               AND status IN ('demoted_digest', 'deferred_quiet', 'digest_batched') \
               AND deliver_at IS NOT NULL AND deliver_at <= $2 \
             ORDER BY deliver_at, created_at"
        )))
        .bind(user_id)
        .bind(now)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        rows.into_iter().map(NotificationRecord::try_from).collect()
    }

    async fn load_laser_queued(
        &self,
        user_id: Uuid,
    ) -> Result<Vec<NotificationRecord>, NotificationError> {
        let rows = sqlx::query_as::<_, NotificationRow>(sqlx::AssertSqlSafe(format!(
            "SELECT {RECORD_COLUMNS} FROM notifications \
             WHERE user_id = $1 AND status = 'queued' AND deliver_at IS NULL \
             ORDER BY created_at"
        )))
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        rows.into_iter().map(NotificationRecord::try_from).collect()
    }

    async fn claim_queued(&self, user_id: Uuid, id: Uuid) -> Result<bool, NotificationError> {
        let result = sqlx::query(
            "UPDATE notifications SET status = 'dispatching', updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 AND status = 'queued' AND deliver_at IS NULL",
        )
        .bind(user_id)
        .bind(id)
        .execute(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        Ok(result.rows_affected() == 1)
    }

    async fn claim_due(
        &self,
        user_id: Uuid,
        id: Uuid,
        now: DateTime<Utc>,
    ) -> Result<bool, NotificationError> {
        let result = sqlx::query(
            "UPDATE notifications SET status = 'dispatching', updated_at = NOW() \
             WHERE user_id = $1 AND id = $2 \
               AND status IN ('demoted_digest', 'deferred_quiet', 'digest_batched') \
               AND deliver_at IS NOT NULL AND deliver_at <= $3",
        )
        .bind(user_id)
        .bind(id)
        .bind(now)
        .execute(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        Ok(result.rows_affected() == 1)
    }

    async fn update_status(
        &self,
        user_id: Uuid,
        id: Uuid,
        status: NotificationStatus,
        deliver_at: Option<DateTime<Utc>>,
        delivered_at: Option<DateTime<Utc>>,
    ) -> Result<(), NotificationError> {
        sqlx::query(
            "UPDATE notifications \
             SET status = $3, deliver_at = $4, delivered_at = $5, updated_at = NOW() \
             WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(id)
        .bind(status.as_str())
        .bind(deliver_at)
        .bind(delivered_at)
        .execute(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        Ok(())
    }

    async fn users_with_due_digest(
        &self,
        now: DateTime<Utc>,
    ) -> Result<Vec<Uuid>, NotificationError> {
        sqlx::query_scalar::<_, Uuid>(
            "SELECT DISTINCT user_id FROM notifications \
             WHERE status IN ('demoted_digest', 'deferred_quiet', 'digest_batched') \
               AND deliver_at IS NOT NULL AND deliver_at <= $1",
        )
        .bind(now)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))
    }

    async fn users_with_laser_queue(&self) -> Result<Vec<Uuid>, NotificationError> {
        sqlx::query_scalar::<_, Uuid>(
            "SELECT DISTINCT user_id FROM notifications \
             WHERE status = 'queued' AND deliver_at IS NULL",
        )
        .fetch_all(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))
    }
}

#[derive(FromRow)]
struct NudgeStateRow {
    consecutive_dismissals: i16,
    cooldown_stage: i16,
    cooldown_until: Option<DateTime<Utc>>,
}

/// Postgres-backed anti-nagging state.
pub struct PgNudgeStateStore {
    pool: PgPool,
}

impl PgNudgeStateStore {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl NudgeStateStore for PgNudgeStateStore {
    async fn get(
        &self,
        user_id: Uuid,
        nudge_type: &str,
    ) -> Result<Option<NudgeState>, NotificationError> {
        let row = sqlx::query_as::<_, NudgeStateRow>(
            "SELECT consecutive_dismissals, cooldown_stage, cooldown_until \
             FROM notification_nudge_state WHERE user_id = $1 AND nudge_type = $2",
        )
        .bind(user_id)
        .bind(nudge_type)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        Ok(row.map(|row| NudgeState {
            consecutive_dismissals: row.consecutive_dismissals,
            cooldown_stage: row.cooldown_stage,
            cooldown_until: row.cooldown_until,
        }))
    }

    async fn record_dismissal(
        &self,
        user_id: Uuid,
        nudge_type: &str,
        now: DateTime<Utc>,
    ) -> Result<CooldownUpdate, NotificationError> {
        let current = self.get(user_id, nudge_type).await?.unwrap_or_default();
        let update = advance_cooldown(current.consecutive_dismissals, current.cooldown_stage);
        let cooldown_until = update
            .cooldown_hours
            .map(|hours| now + chrono::Duration::hours(hours))
            .or(current.cooldown_until);
        sqlx::query(
            "INSERT INTO notification_nudge_state \
             (user_id, nudge_type, consecutive_dismissals, cooldown_stage, cooldown_until) \
             VALUES ($1, $2, $3, $4, $5) \
             ON CONFLICT (user_id, nudge_type) DO UPDATE \
             SET consecutive_dismissals = $3, cooldown_stage = $4, \
                 cooldown_until = $5, updated_at = NOW()",
        )
        .bind(user_id)
        .bind(nudge_type)
        .bind(update.consecutive_dismissals)
        .bind(update.cooldown_stage)
        .bind(cooldown_until)
        .execute(&self.pool)
        .await
        .map_err(|error| NotificationError::Store(error.to_string()))?;
        Ok(update)
    }
}

/// Postgres-backed Laser Mode lookup over the existing `laser_sessions` table.
pub struct PgLaserStateProvider {
    pool: PgPool,
}

impl PgLaserStateProvider {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl LaserStateProvider for PgLaserStateProvider {
    async fn is_active(&self, user_id: Uuid) -> Result<bool, NotificationError> {
        sqlx::query_scalar::<_, bool>(
            "SELECT EXISTS(SELECT 1 FROM laser_sessions WHERE user_id = $1 AND ended_at IS NULL)",
        )
        .bind(user_id)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| NotificationError::LaserState(error.to_string()))
    }
}

/// Postgres-backed APNs token reader over the existing `devices` table.
pub struct PgDeviceTokenReader {
    pool: PgPool,
}

impl PgDeviceTokenReader {
    /// Wraps the shared pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl DeviceTokenReader for PgDeviceTokenReader {
    async fn tokens(&self, user_id: Uuid) -> Result<Vec<DeviceToken>, NotificationError> {
        let rows = sqlx::query_as::<_, (Uuid, String)>(
            "SELECT id, apns_token FROM devices \
             WHERE user_id = $1 AND apns_token IS NOT NULL \
               AND platform IN ('ios', 'macos') \
             ORDER BY last_seen_at DESC NULLS LAST",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| NotificationError::Tokens(error.to_string()))?;
        Ok(rows
            .into_iter()
            .map(|(device_id, token)| DeviceToken { device_id, token })
            .collect())
    }
}
