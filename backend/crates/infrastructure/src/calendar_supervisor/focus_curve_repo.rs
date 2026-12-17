//! Learned Hourly Focus Curve source over the `activity_sessions`
//! TimescaleDB hypertable (TASK-501; Doc 02 §2.4-11).
//!
//! Aggregates the trailing 14 local days weighted by focus class:
//! `deep_work` = 1.0, `work_maintenance` = 0.5, `drift`/unclassified = 0.0.
//! Every statement is tenanted by `user_id`.

use async_trait::async_trait;
use chrono::{Duration, NaiveDate};
use lifeos_application::calendar_supervisor::ports::{FocusCurveSource, FocusHistogramData};
use lifeos_application::calendar_supervisor::SupervisorServiceError;
use lifeos_domain::calendar_supervisor::local_minute_to_utc;
use sqlx::{FromRow, PgPool};
use uuid::Uuid;

/// Trailing telemetry window (Days 1–14 stay on the chronotype preset).
pub const FOCUS_CURVE_WINDOW_DAYS: i64 = 14;
/// Deep-work weight expressed in hundredths.
const WEIGHT_DEEP_WORK: i64 = 100;
/// Work-maintenance weight expressed in hundredths.
const WEIGHT_MAINTENANCE: i64 = 50;

#[derive(Debug, FromRow)]
struct HourRow {
    local_hour: i32,
    focus_class: Option<String>,
    total_secs: i64,
}

/// PostgreSQL adapter over `activity_sessions`.
pub struct PgFocusCurveSource {
    pool: PgPool,
}

impl PgFocusCurveSource {
    /// Wraps an existing connection pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

fn weight_for(focus_class: Option<&str>) -> i64 {
    match focus_class {
        Some("deep_work") => WEIGHT_DEEP_WORK,
        Some("work_maintenance") => WEIGHT_MAINTENANCE,
        _ => 0,
    }
}

#[async_trait]
impl FocusCurveSource for PgFocusCurveSource {
    async fn load(
        &self,
        user_id: Uuid,
        as_of: NaiveDate,
        utc_offset_seconds: i32,
    ) -> Result<FocusHistogramData, SupervisorServiceError> {
        let since = local_minute_to_utc(
            as_of - Duration::days(FOCUS_CURVE_WINDOW_DAYS),
            utc_offset_seconds,
            0,
        );
        let until = local_minute_to_utc(as_of + Duration::days(1), utc_offset_seconds, 0);
        let rows = sqlx::query_as::<_, HourRow>(
            "SELECT EXTRACT(HOUR FROM (started_at + ($3::int * INTERVAL '1 second')))::int \
                    AS local_hour, \
                    focus_class, COALESCE(SUM(duration_sec), 0)::bigint AS total_secs \
             FROM activity_sessions \
             WHERE user_id = $1 AND started_at >= $2 AND started_at < $4 \
             GROUP BY 1, 2",
        )
        .bind(user_id)
        .bind(since)
        .bind(utc_offset_seconds)
        .bind(until)
        .fetch_all(&self.pool)
        .await
        .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        let mut weighted_minutes_by_hour = [0_u32; 24];
        for row in rows {
            let weight = weight_for(row.focus_class.as_deref());
            if weight == 0 {
                continue;
            }
            let hour = usize::try_from(row.local_hour).unwrap_or(0) % 24;
            let weighted_seconds = row.total_secs.max(0) * weight / 100;
            let minutes = u32::try_from(weighted_seconds / 60).unwrap_or(u32::MAX);
            weighted_minutes_by_hour[hour] = weighted_minutes_by_hour[hour].saturating_add(minutes);
        }
        let days: i64 = sqlx::query_scalar(
            "SELECT COUNT(DISTINCT \
                    (started_at + ($3::int * INTERVAL '1 second'))::date)::bigint \
             FROM activity_sessions \
             WHERE user_id = $1 AND started_at >= $2 AND started_at < $4",
        )
        .bind(user_id)
        .bind(since)
        .bind(utc_offset_seconds)
        .bind(until)
        .fetch_one(&self.pool)
        .await
        .map_err(|error| SupervisorServiceError::Store(error.to_string()))?;
        let days_observed = u32::try_from(days.max(0)).unwrap_or(u32::MAX);
        Ok(FocusHistogramData {
            weighted_minutes_by_hour,
            days_observed,
        })
    }
}
