//! SQLx registration adapter for the Google Calendar connector — stores one
//! `mcp_servers` row per connected Google account (`name =
//! 'google-calendar:<connection_id>'`, tenanted on every statement; Doc 06
//! §2.4-10).

use async_trait::async_trait;
use lifeos_application::connectors::calendar::{
    CalendarRegistrationRepository, CalendarServiceError,
};
use sqlx::PgPool;
use uuid::Uuid;

/// Legacy single-account registration name kept for reference/backfill.
pub const GOOGLE_CALENDAR_REGISTRATION_NAME: &str = "google-calendar:primary";
/// Provider endpoint stored on the registration row.
pub const GOOGLE_CALENDAR_ENDPOINT: &str = "https://www.googleapis.com/calendar/v3";

/// PostgreSQL Google Calendar registration repository.
pub struct PgCalendarRegistrationRepository {
    pool: PgPool,
}

impl PgCalendarRegistrationRepository {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

#[async_trait]
impl CalendarRegistrationRepository for PgCalendarRegistrationRepository {
    async fn list(&self, user_id: Uuid) -> Result<Vec<Uuid>, CalendarServiceError> {
        sqlx::query_scalar::<_, Uuid>(
            "SELECT id FROM mcp_servers WHERE user_id = $1 \
               AND name LIKE 'google-calendar:%' \
             ORDER BY created_at, id",
        )
        .bind(user_id)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))
    }

    async fn ensure(&self, user_id: Uuid, connector_id: Uuid) -> Result<(), CalendarServiceError> {
        let name = format!("google-calendar:{connector_id}");
        sqlx::query(
            "INSERT INTO mcp_servers (id, user_id, name, transport, endpoint_or_cmd) \
             VALUES ($1, $2, $3, 'streamable_http', $4) \
             ON CONFLICT (id) DO NOTHING",
        )
        .bind(connector_id)
        .bind(user_id)
        .bind(&name)
        .bind(GOOGLE_CALENDAR_ENDPOINT)
        .execute(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(())
    }

    async fn delete(
        &self,
        user_id: Uuid,
        connector_id: Uuid,
    ) -> Result<bool, CalendarServiceError> {
        let result = sqlx::query(
            "DELETE FROM mcp_servers WHERE user_id = $1 AND id = $2 \
               AND name LIKE 'google-calendar:%'",
        )
        .bind(user_id)
        .bind(connector_id)
        .execute(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(result.rows_affected() > 0)
    }
}
