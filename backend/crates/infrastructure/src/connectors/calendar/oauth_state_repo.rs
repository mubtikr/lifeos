//! SQLx adapters for the single-use Google OAuth state store and the Google
//! Calendar connection metadata table (T-P4-01).

use async_trait::async_trait;
use chrono::{DateTime, Utc};
use lifeos_application::connectors::calendar::{
    CalendarConnection, CalendarConnectionRepository, CalendarOAuthStateStore, CalendarServiceError,
};
use sha2::{Digest, Sha256};
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

/// Lowercase hex SHA-256 of the opaque state value (raw states are never
/// persisted).
fn state_hash(state: &str) -> String {
    hex::encode(Sha256::digest(state.as_bytes()))
}

/// PostgreSQL single-use OAuth state repository (`google_oauth_states`).
pub struct PgCalendarOAuthStateStore {
    pool: PgPool,
}

impl PgCalendarOAuthStateStore {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl CalendarOAuthStateStore for PgCalendarOAuthStateStore {
    async fn save(
        &self,
        user_id: Uuid,
        state: &str,
        expires_at: DateTime<Utc>,
        now: DateTime<Utc>,
    ) -> Result<(), CalendarServiceError> {
        let hash = state_hash(state);
        sqlx::query(
            "INSERT INTO google_oauth_states (state_hash, user_id, expires_at, created_at) \
             VALUES ($1, $2, $3, $4)",
        )
        .bind(hash)
        .bind(user_id)
        .bind(expires_at)
        .bind(now)
        .execute(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(())
    }

    async fn consume(&self, state: &str, now: DateTime<Utc>) -> Result<Uuid, CalendarServiceError> {
        #[derive(FromRow)]
        struct StateRow {
            consumed_at: Option<DateTime<Utc>>,
            expires_at: DateTime<Utc>,
        }
        let hash = state_hash(state);
        // Atomic single-use claim: only a live, unconsumed row can be claimed.
        let claimed = sqlx::query_scalar::<_, Uuid>(
            "UPDATE google_oauth_states SET consumed_at = $2 \
             WHERE state_hash = $1 AND consumed_at IS NULL AND expires_at > $2 \
             RETURNING user_id",
        )
        .bind(&hash)
        .bind(now)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        if let Some(user_id) = claimed {
            return Ok(user_id);
        }
        let row = sqlx::query_as::<_, StateRow>(
            "SELECT consumed_at, expires_at FROM google_oauth_states WHERE state_hash = $1",
        )
        .bind(&hash)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        match row {
            Some(row) if row.consumed_at.is_none() && row.expires_at <= now => {
                Err(CalendarServiceError::StateExpired)
            }
            _ => Err(CalendarServiceError::InvalidState),
        }
    }
}

/// PostgreSQL Google Calendar connection metadata repository (one row per
/// connected Google account; `id` matches the encrypted registration row id).
pub struct PgCalendarConnectionRepository {
    pool: PgPool,
}

impl PgCalendarConnectionRepository {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[derive(FromRow)]
struct ConnectionRow {
    id: Uuid,
    email: Option<String>,
    calendar_id: Option<String>,
    connected_at: DateTime<Utc>,
    last_sync_at: Option<DateTime<Utc>>,
    last_error: Option<String>,
}

impl ConnectionRow {
    fn into_connection(self) -> CalendarConnection {
        CalendarConnection {
            id: self.id,
            email: self.email,
            calendar_id: self.calendar_id,
            connected_at: Some(self.connected_at),
            last_sync_at: self.last_sync_at,
            last_error: self.last_error,
        }
    }
}

#[async_trait]
impl CalendarConnectionRepository for PgCalendarConnectionRepository {
    async fn list(&self, user_id: Uuid) -> Result<Vec<CalendarConnection>, CalendarServiceError> {
        let rows = sqlx::query_as::<_, ConnectionRow>(
            "SELECT id, email, calendar_id, connected_at, last_sync_at, last_error \
             FROM google_calendar_connections WHERE user_id = $1 ORDER BY connected_at, id",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(rows
            .into_iter()
            .map(ConnectionRow::into_connection)
            .collect())
    }

    async fn find(
        &self,
        user_id: Uuid,
        connection_id: Uuid,
    ) -> Result<Option<CalendarConnection>, CalendarServiceError> {
        let row = sqlx::query_as::<_, ConnectionRow>(
            "SELECT id, email, calendar_id, connected_at, last_sync_at, last_error \
             FROM google_calendar_connections WHERE user_id = $1 AND id = $2",
        )
        .bind(user_id)
        .bind(connection_id)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(row.map(ConnectionRow::into_connection))
    }

    async fn find_by_email(
        &self,
        user_id: Uuid,
        email: &str,
    ) -> Result<Option<CalendarConnection>, CalendarServiceError> {
        let row = sqlx::query_as::<_, ConnectionRow>(
            "SELECT id, email, calendar_id, connected_at, last_sync_at, last_error \
             FROM google_calendar_connections \
             WHERE user_id = $1 AND lower(email) = lower($2) \
             ORDER BY connected_at, id LIMIT 1",
        )
        .bind(user_id)
        .bind(email.trim())
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(row.map(ConnectionRow::into_connection))
    }

    async fn upsert_connected(
        &self,
        user_id: Uuid,
        connection_id: Uuid,
        email: Option<&str>,
        calendar_id: Option<&str>,
        now: DateTime<Utc>,
    ) -> Result<(), CalendarServiceError> {
        sqlx::query(
            "INSERT INTO google_calendar_connections \
               (id, user_id, email, calendar_id, connected_at, last_error, updated_at) \
             VALUES ($1, $2, $3, $4, $5, NULL, $5) \
             ON CONFLICT (id) DO UPDATE SET \
               email = COALESCE(EXCLUDED.email, google_calendar_connections.email), \
               calendar_id = COALESCE(EXCLUDED.calendar_id, google_calendar_connections.calendar_id), \
               connected_at = EXCLUDED.connected_at, \
               last_error = NULL, \
               updated_at = EXCLUDED.updated_at",
        )
        .bind(connection_id)
        .bind(user_id)
        .bind(email.map(str::trim).filter(|value| !value.is_empty()))
        .bind(calendar_id)
        .bind(now)
        .execute(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(())
    }

    async fn clear(
        &self,
        user_id: Uuid,
        connection_id: Uuid,
    ) -> Result<bool, CalendarServiceError> {
        let result =
            sqlx::query("DELETE FROM google_calendar_connections WHERE user_id = $1 AND id = $2")
                .bind(user_id)
                .bind(connection_id)
                .execute(&self.pool)
                .await
                .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(result.rows_affected() > 0)
    }

    async fn clear_all(&self, user_id: Uuid) -> Result<(), CalendarServiceError> {
        sqlx::query("DELETE FROM google_calendar_connections WHERE user_id = $1")
            .bind(user_id)
            .execute(&self.pool)
            .await
            .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(())
    }
}
