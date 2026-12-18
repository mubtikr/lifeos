//! SQLx Laser Mode adapter (TASK-106): start/pause/replay over
//! `laser_sessions`, tenanted on `user_id` on every statement.

use async_trait::async_trait;
use chrono::NaiveDate;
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
        // Atomic against concurrent starts: the partial unique index
        // `uq_laser_sessions_user_active` arbitrates the race and the loser
        // gets `None` (mapped to 409 `laser_already_active`), never a raw
        // unique-violation 500.
        let sql = format!(
            "INSERT INTO laser_sessions \
             (user_id, highlight_id, started_at, mode, client_event_id, created_at, updated_at) \
             VALUES ($1::uuid, $2, NOW(), $3, $4, NOW(), NOW()) \
             ON CONFLICT (user_id) WHERE ended_at IS NULL DO NOTHING \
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
        pause_kind: lifeos_domain::time_focus::PauseKind,
    ) -> Result<Option<LaserSessionRecord>, TimeFocusError> {
        let sql = format!(
            "UPDATE laser_sessions \
             SET ended_at = NOW(), paused_by_client_event_id = $3, pause_kind = $4, \
                 updated_at = NOW() \
             WHERE user_id = $1::uuid AND id = $2 AND ended_at IS NULL \
             RETURNING {LASER_COLUMNS}"
        );
        let row = sqlx::query_as::<_, LaserRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(session_id)
            .bind(client_event_id)
            .bind(pause_kind.as_str())
            .fetch_optional(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        Ok(row.map(LaserSessionRecord::from))
    }

    async fn complete_laser(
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

    async fn laser_sessions_between(
        &self,
        user_id: Uuid,
        from: NaiveDate,
        to: NaiveDate,
    ) -> Result<Vec<LaserSessionRecord>, TimeFocusError> {
        let (start, _) = self.day_bounds_utc(user_id, from).await?;
        let day_after = to
            .succ_opt()
            .ok_or_else(|| TimeFocusError::store("invalid range end"))?;
        let (_, end) = self.day_bounds_utc(user_id, day_after).await?;
        let sql = format!(
            "SELECT {LASER_COLUMNS} FROM laser_sessions \
             WHERE user_id = $1::uuid AND started_at >= $2 AND started_at < $3 \
             ORDER BY started_at DESC, id DESC LIMIT 500"
        );
        let rows = sqlx::query_as::<_, LaserRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(start)
            .bind(end)
            .fetch_all(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        Ok(rows.into_iter().map(LaserSessionRecord::from).collect())
    }
}
