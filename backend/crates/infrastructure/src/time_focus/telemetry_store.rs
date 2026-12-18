//! SQLx passive-telemetry adapter (TASK-106): idempotent batch ingest into
//! the TimescaleDB `activity_sessions` hypertable and the tenanted focus
//! breakdown query. Every statement is tenanted on `user_id`.

use async_trait::async_trait;
use chrono::{NaiveDate, TimeZone, Utc};
use chrono_tz::Tz;
use lifeos_application::time_focus::ports::{
    FocusSummary, HighlightRecord, LaserSessionRecord, TelemetryBlockRecord,
    TelemetryInsertOutcome, TelemetryStore,
};
use lifeos_application::time_focus::TimeFocusError;
use sqlx::QueryBuilder;
use uuid::Uuid;

use super::store::{HighlightRow, PgTimeFocusStore, HIGHLIGHT_COLUMNS};

#[derive(sqlx::FromRow)]
pub(super) struct LaserRow {
    pub(super) id: Uuid,
    pub(super) highlight_id: Option<Uuid>,
    pub(super) started_at: chrono::DateTime<Utc>,
    pub(super) ended_at: Option<chrono::DateTime<Utc>>,
    pub(super) mode: String,
    pub(super) client_event_id: Option<String>,
    pub(super) pause_kind: Option<String>,
}

impl From<LaserRow> for LaserSessionRecord {
    fn from(row: LaserRow) -> Self {
        Self {
            id: row.id,
            highlight_id: row.highlight_id,
            started_at: row.started_at,
            ended_at: row.ended_at,
            mode: row.mode,
            client_event_id: row.client_event_id,
            pause_kind: row
                .pause_kind
                .as_deref()
                .and_then(lifeos_domain::time_focus::PauseKind::parse),
        }
    }
}

pub(super) const LASER_COLUMNS: &str =
    "id, highlight_id, started_at, ended_at, mode, client_event_id, pause_kind";

#[async_trait]
impl TelemetryStore for PgTimeFocusStore {
    async fn today_in_user_timezone(&self, user_id: Uuid) -> Result<NaiveDate, TimeFocusError> {
        let timezone: Option<String> =
            sqlx::query_scalar("SELECT timezone FROM users WHERE id = $1::uuid")
                .bind(user_id)
                .fetch_optional(self.pool())
                .await
                .map_err(TimeFocusError::store)?;
        let timezone = timezone.ok_or(TimeFocusError::NotFound("user"))?;
        let zone = timezone.parse::<Tz>().unwrap_or(chrono_tz::UTC);
        Ok(Utc::now().with_timezone(&zone).date_naive())
    }

    async fn insert_telemetry_blocks(
        &self,
        user_id: Uuid,
        blocks: &[TelemetryBlockRecord],
    ) -> Result<TelemetryInsertOutcome, TimeFocusError> {
        if blocks.is_empty() {
            return Ok(TelemetryInsertOutcome {
                persisted: 0,
                duplicates: 0,
            });
        }
        let mut builder: QueryBuilder<sqlx::Postgres> = QueryBuilder::new(
            "INSERT INTO activity_sessions \
             (user_id, started_at, duration_sec, device_id, app_bundle_id, sanitized_domain, \
              focus_class, client_event_id) ",
        );
        builder.push_values(blocks, |mut row, block| {
            row.push_bind(user_id)
                .push_bind(block.started_at)
                .push_bind(block.duration_sec)
                .push_bind(block.device_id)
                .push_bind(block.app_bundle_id.as_deref())
                .push_bind(block.sanitized_domain.as_deref())
                .push_bind(block.focus_class.as_str())
                .push_bind(block.client_event_id.as_str());
        });
        // TimescaleDB requires the partition column (`started_at`) in every
        // unique constraint, so the conflict target carries all three columns.
        builder.push(
            " ON CONFLICT (user_id, client_event_id, started_at) DO NOTHING \
             RETURNING client_event_id",
        );
        let rows: Vec<(String,)> = builder
            .build_query_as()
            .fetch_all(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        let persisted = u32::try_from(rows.len()).unwrap_or(u32::MAX);
        let total = u32::try_from(blocks.len()).unwrap_or(u32::MAX);
        Ok(TelemetryInsertOutcome {
            persisted,
            duplicates: total.saturating_sub(persisted),
        })
    }

    async fn highlight_for_day(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Option<HighlightRecord>, TimeFocusError> {
        let sql = format!(
            "SELECT {HIGHLIGHT_COLUMNS} FROM daily_highlights \
             WHERE user_id = $1::uuid AND date = $2 AND status = 'locked'"
        );
        let row = sqlx::query_as::<_, HighlightRow>(sqlx::AssertSqlSafe(sql))
            .bind(user_id)
            .bind(date)
            .fetch_optional(self.pool())
            .await
            .map_err(TimeFocusError::store)?;
        row.map(TryInto::try_into).transpose()
    }

    async fn focus_summary(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<FocusSummary, TimeFocusError> {
        let (start, end) = self.day_bounds_utc(user_id, date).await?;
        let rows: Vec<(Option<String>, i64)> = sqlx::query_as(
            "SELECT focus_class, COALESCE(SUM(duration_sec), 0)::bigint AS seconds \
             FROM activity_sessions \
             WHERE user_id = $1::uuid AND started_at >= $2 AND started_at < $3 \
             GROUP BY focus_class",
        )
        .bind(user_id)
        .bind(start)
        .bind(end)
        .fetch_all(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        let mut summary = FocusSummary::default();
        for (class, seconds) in rows {
            match class.as_deref() {
                Some("deep_work") => summary.deep_work_sec += seconds,
                Some("work_maintenance") => summary.work_maintenance_sec += seconds,
                Some("drift") => summary.drift_sec += seconds,
                _ => summary.other_sec += seconds,
            }
            summary.total_sec += seconds;
        }
        Ok(summary)
    }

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

    async fn list_telemetry_blocks(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<Vec<TelemetryBlockRecord>, TimeFocusError> {
        let (start, end) = self.day_bounds_utc(user_id, date).await?;
        let rows: Vec<TelemetryBlockRow> = sqlx::query_as(
            "SELECT client_event_id, started_at, duration_sec, device_id, app_bundle_id, \
                    sanitized_domain, focus_class \
             FROM activity_sessions \
             WHERE user_id = $1::uuid AND started_at >= $2 AND started_at < $3 \
             ORDER BY started_at ASC, client_event_id ASC LIMIT 5000",
        )
        .bind(user_id)
        .bind(start)
        .bind(end)
        .fetch_all(self.pool())
        .await
        .map_err(TimeFocusError::store)?;
        Ok(rows.into_iter().map(TelemetryBlockRecord::from).collect())
    }
}

#[derive(sqlx::FromRow)]
struct TelemetryBlockRow {
    client_event_id: String,
    started_at: chrono::DateTime<Utc>,
    duration_sec: i32,
    device_id: Option<Uuid>,
    app_bundle_id: Option<String>,
    sanitized_domain: Option<String>,
    focus_class: Option<String>,
}

impl From<TelemetryBlockRow> for TelemetryBlockRecord {
    fn from(row: TelemetryBlockRow) -> Self {
        Self {
            client_event_id: row.client_event_id,
            started_at: row.started_at,
            duration_sec: row.duration_sec,
            device_id: row.device_id,
            app_bundle_id: row.app_bundle_id,
            sanitized_domain: row.sanitized_domain,
            focus_class: row.focus_class.unwrap_or_else(|| "other".to_owned()),
        }
    }
}

impl PgTimeFocusStore {
    /// The UTC `[start, end)` bounds of one calendar day in the user's zone.
    pub(super) async fn day_bounds_utc(
        &self,
        user_id: Uuid,
        date: NaiveDate,
    ) -> Result<(chrono::DateTime<Utc>, chrono::DateTime<Utc>), TimeFocusError> {
        let timezone: Option<String> =
            sqlx::query_scalar("SELECT timezone FROM users WHERE id = $1::uuid")
                .bind(user_id)
                .fetch_optional(self.pool())
                .await
                .map_err(TimeFocusError::store)?;
        let zone = timezone
            .and_then(|raw| raw.parse::<Tz>().ok())
            .unwrap_or(chrono_tz::UTC);
        let start_local = date
            .and_hms_opt(0, 0, 0)
            .ok_or_else(|| TimeFocusError::store("invalid day start"))?;
        let next = date
            .succ_opt()
            .ok_or_else(|| TimeFocusError::store("invalid next day"))?;
        let end_local = next
            .and_hms_opt(0, 0, 0)
            .ok_or_else(|| TimeFocusError::store("invalid day end"))?;
        let start = zone
            .from_local_datetime(&start_local)
            .earliest()
            .ok_or_else(|| TimeFocusError::store("ambiguous day start"))?
            .with_timezone(&Utc);
        let end = zone
            .from_local_datetime(&end_local)
            .earliest()
            .ok_or_else(|| TimeFocusError::store("ambiguous day end"))?
            .with_timezone(&Utc);
        Ok((start, end))
    }
}
