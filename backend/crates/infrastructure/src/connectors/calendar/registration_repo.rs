//! SQLx registration adapter for the Google Calendar connector — stores the
//! registration row in `mcp_servers` as `name = 'google-calendar:primary'`
//! (tenanted on every statement; Doc 06 §2.4-10).

use async_trait::async_trait;
use lifeos_application::connectors::calendar::{
    CalendarRegistrationRepository, CalendarServiceError,
};
use sqlx::PgPool;
use uuid::Uuid;

/// Fixed registration name; one Google Calendar account per user.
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
    async fn ensure(&self, user_id: Uuid) -> Result<Uuid, CalendarServiceError> {
        if let Some(existing) = self.find(user_id).await? {
            return Ok(existing);
        }
        sqlx::query_scalar::<_, Uuid>(
            "INSERT INTO mcp_servers (user_id, name, transport, endpoint_or_cmd) \
             VALUES ($1, $2, 'streamable_http', $3) RETURNING id",
        )
        .bind(user_id)
        .bind(GOOGLE_CALENDAR_REGISTRATION_NAME)
        .bind(GOOGLE_CALENDAR_ENDPOINT)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))
    }

    async fn find(&self, user_id: Uuid) -> Result<Option<Uuid>, CalendarServiceError> {
        sqlx::query_scalar::<_, Uuid>(
            "SELECT id FROM mcp_servers WHERE user_id = $1 AND name = $2 \
             ORDER BY created_at, id LIMIT 1",
        )
        .bind(user_id)
        .bind(GOOGLE_CALENDAR_REGISTRATION_NAME)
        .fetch_optional(&self.pool)
        .await
        .map_err(|error| CalendarServiceError::store(error.to_string()))
    }

    async fn delete(&self, user_id: Uuid) -> Result<bool, CalendarServiceError> {
        let result = sqlx::query("DELETE FROM mcp_servers WHERE user_id = $1 AND name = $2")
            .bind(user_id)
            .bind(GOOGLE_CALENDAR_REGISTRATION_NAME)
            .execute(&self.pool)
            .await
            .map_err(|error| CalendarServiceError::store(error.to_string()))?;
        Ok(result.rows_affected() > 0)
    }
}
