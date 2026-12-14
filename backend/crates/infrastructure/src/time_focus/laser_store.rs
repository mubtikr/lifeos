//! SQLx Laser Mode adapter (TASK-106): start/pause/replay over
//! `laser_sessions`, tenanted on `user_id` on every statement.

use async_trait::async_trait;
use lifeos_application::time_focus::ports::{LaserSessionRecord, LaserStore};
use lifeos_application::time_focus::TimeFocusError;
use uuid::Uuid;

use super::store::PgTimeFocusStore;
use super::telemetry_store::{LaserRow, LASER_COLUMNS};

#[async_trait]
impl LaserStore for PgTimeFocusStore {
    async fn active_laser_session(
        &self,
        user_id: Uuid,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {LASER_COLUMNS} FROM laser_sessions \
             WHERE user_id = $1::uuid AND ended_at IS NULL \
             ORDER BY started_at DESC LIMIT 1"
        );
        let row = sqlx::query_as::<_, LaserRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .fetch_optional(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(LaserSessionRecord::from))
    }

    async fn find_laser_by_client_event(
        &self,
        user_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {LASER_COLUMNS} FROM laser_sessions \
             WHERE user_id = $1::uuid \
               AND (client_event_id = $2 OR paused_by_client_event_id = $2) \
             ORDER BY started_at DESC LIMIT 1"
        );
        let row = sqlx::query_as::<_, LaserRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(client_event_id)
            .fetch_optional(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(LaserSessionRecord::from))
    }

    async fn start_laser(
        &self,
        user_id: Uuid,
        highlight_id: Uuid,
        mode: &str,
        client_event_id: &str,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
        // The single-active partial unique index is the invariant; the
        // NOT EXISTS guard turns a raced start into a clean `None` instead of
        // a raw unique-violation 500.
        let sql = format!(
            "INSERT INTO laser_sessions \
             (user_id, highlight_id, started_at, mode, client_event_id, created_at, updated_at) \
             SELECT $1::uuid, $2, NOW(), $3, $4, NOW(), NOW() \
             WHERE NOT EXISTS ( \
               SELECT 1 FROM laser_sessions WHERE user_id = $1::uuid AND ended_at IS NULL \
             ) \
             RETURNING {LASER_COLUMNS}"
        );
        let row = sqlx::query_as::<_, LaserRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(highlight_id)
            .bind(mode)
            .bind(client_event_id)
            .fetch_optional(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(LaserSessionRecord::from))
    }

    async fn pause_laser(
        &self,
        user_id: Uuid,
        session_id: Uuid,
        client_event_id: &str,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
        let sql = format!(
            "UPDATE laser_sessions \
             SET ended_at = NOW(), paused_by_client_event_id = $3, updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 AND ended_at IS NULL \
             RETURNING {LASER_COLUMNS}"
        );
        let row = sqlx::query_as::<_, LaserRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(session_id)
            .bind(client_event_id)
            .fetch_optional(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(LaserSessionRecord::from))
    }
}
